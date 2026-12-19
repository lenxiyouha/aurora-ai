#!/usr/bin/env bash
# 在 macOS CI Runner 上构建并导出「已签名 IPA」。
#
# 由 .github/workflows/ios.yml 调用，需要以下环境变量（均来自仓库 Secrets）：
#   CERT_P12_BASE64      Apple Distribution 证书 .p12 的 Base64（单行）
#   CERT_PASSWORD        .p12 导出密码
#   PROFILE_BASE64       App Store / Ad Hoc 描述文件 .mobileprovision 的 Base64（单行）
#   PROFILE_NAME         描述文件在 Xcode 中显示的名称（PROVISIONING_PROFILE_SPECIFIER）
#   TEAM_ID              Apple Developer Team ID
#   EXPORT_METHOD        development | ad-hoc | app-store-connect | enterprise
#   KEYCHAIN_PASSWORD    临时 keychain 的随机密码（任意字符串）
#
# 产物：dist/aurora_ai-signed.ipa
set -euo pipefail

: "${CERT_P12_BASE64:?缺少 CERT_P12_BASE64}"
: "${CERT_PASSWORD:?缺少 CERT_PASSWORD}"
: "${PROFILE_BASE64:?缺少 PROFILE_BASE64}"
: "${PROFILE_NAME:?缺少 PROFILE_NAME}"
: "${TEAM_ID:?缺少 TEAM_ID}"
: "${EXPORT_METHOD:?缺少 EXPORT_METHOD}"
: "${KEYCHAIN_PASSWORD:?缺少 KEYCHAIN_PASSWORD}"
: "${RUNNER_TEMP:?缺少 RUNNER_TEMP}"

WORK="${RUNNER_TEMP}/ios-signing"
KEYCHAIN="${WORK}/signing.keychain-db"
ARCHIVE="${WORK}/Runner.xcarchive"
EXPORT_DIR="${WORK}/export"
mkdir -p "${WORK}" dist

cleanup() {
  security delete-keychain "${KEYCHAIN}" >/dev/null 2>&1 || true
  rm -rf "${WORK}"
}
trap cleanup EXIT

# 1. 写入证书与描述文件
printf '%s' "${CERT_P12_BASE64}" | base64 --decode > "${WORK}/cert.p12"
printf '%s' "${PROFILE_BASE64}" | base64 --decode > "${WORK}/profile.mobileprovision"

# 2. 创建临时 keychain 并导入签名证书
security create-keychain -p "${KEYCHAIN_PASSWORD}" "${KEYCHAIN}"
security set-keychain-settings -lut 21600 "${KEYCHAIN}"
security unlock-keychain -p "${KEYCHAIN_PASSWORD}" "${KEYCHAIN}"
security import "${WORK}/cert.p12" -P "${CERT_PASSWORD}" -A -t cert -f pkcs12 -k "${KEYCHAIN}"
# 保留 runner 原有 keychain，并把临时 keychain 放到搜索列表最前
EXISTING_KEYCHAINS=$(security list-keychains -d user | sed -e 's/^[[:space:]]*"//' -e 's/"$//' | tr '\n' ' ')
# shellcheck disable=SC2086
security list-keychains -d user -s "${KEYCHAIN}" ${EXISTING_KEYCHAINS}
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "${KEYCHAIN_PASSWORD}" "${KEYCHAIN}" >/dev/null

# 3. 安装描述文件
PROFILE_DIR="${HOME}/Library/MobileDevice/Provisioning Profiles"
mkdir -p "${PROFILE_DIR}"
cp "${WORK}/profile.mobileprovision" "${PROFILE_DIR}/ci.mobileprovision"

# 4. 只生成 Flutter 配置（Generated.xcconfig、Pods 等），编译交给 xcodebuild 以携带签名参数
flutter build ios --release --config-only

# 5. 归档
xcodebuild \
  -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -archivePath "${ARCHIVE}" \
  DEVELOPMENT_TEAM="${TEAM_ID}" \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="Apple Distribution" \
  PROVISIONING_PROFILE_SPECIFIER="${PROFILE_NAME}" \
  -quiet \
  archive

# 6. 生成 ExportOptions.plist
BUNDLE_ID=$(/usr/libexec/PlistBuddy -c 'Print :ApplicationProperties:CFBundleIdentifier' "${ARCHIVE}/Info.plist")
PLIST="${WORK}/ExportOptions.plist"
cat > "${PLIST}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key>
  <string>${EXPORT_METHOD}</string>
  <key>teamID</key>
  <string>${TEAM_ID}</string>
  <key>signingStyle</key>
  <string>manual</string>
  <key>signingCertificate</key>
  <string>Apple Distribution</string>
  <key>provisioningProfiles</key>
  <dict>
    <key>${BUNDLE_ID}</key>
    <string>${PROFILE_NAME}</string>
  </dict>
  <key>stripSwiftSymbols</key>
  <true/>
  <key>compileBitcode</key>
  <false/>
  <key>generateAppStoreInformation</key>
  <false/>
  <key>destination</key>
  <string>export</string>
</dict>
</plist>
EOF

# 7. 导出 IPA
xcodebuild \
  -exportArchive \
  -archivePath "${ARCHIVE}" \
  -exportOptionsPlist "${PLIST}" \
  -exportPath "${EXPORT_DIR}" \
  -quiet

IPA=$(find "${EXPORT_DIR}" -maxdepth 1 -name '*.ipa' | head -n 1)
if [ -z "${IPA}" ]; then
  echo "未找到导出的 IPA" >&2
  exit 1
fi
cp "${IPA}" dist/aurora_ai-signed.ipa
ls -lh dist/aurora_ai-signed.ipa
