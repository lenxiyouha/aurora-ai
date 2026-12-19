# Aurora — Material 3 Expressive 的 AI 对话客户端（iOS）

一个用 Flutter 编写的单页 AI 对话客户端：视觉与动效完整采用 **Material 3 Expressive**（Android 16/17 设计语言），交互手感和平台适配面向 **iOS**，并在键盘呼出时实现类似 Apple Intelligence 的「从底部涌出」弹簧显现动画。

- 目标平台：iOS 15+（同时可在 Android / Web / 桌面运行，便于预览调试）
- 全部颜色来自 `Theme.of(context).colorScheme`，界面代码零硬编码色值
- 全部运动由真实弹簧物理驱动（拒绝 `easing + duration` 的表达层动效）
- 键盘动画由 `flutter_keyboard_controller` 逐帧驱动，不使用 `Scaffold.resizeToAvoidBottomInset`

---

## 1. 快速开始

### 环境要求

| 项目 | 版本 |
|---|---|
| Flutter | **3.50.x（稳定版）**，最低 3.47（Material 已拆分为独立的 `material_ui` 包） |
| Dart | 3.14+ |
| Xcode（iOS 构建） | 16+，CocoaPods 1.15+ |
| iOS 部署目标 | 15.0 |

> 若 `flutter pub get` 访问 pub.dev 较慢，可临时切换国内镜像：
>
> ```bash
> export PUB_HOSTED_URL=https://pub.flutter-io.cn
> flutter pub get
> ```

### 主要依赖

| 包 | 版本 | 用途 |
|---|---|---|
| `material_ui` | ^1.14.0 | Flutter 3.47+ 独立的 Material 组件库（含 15 个 `*Emphasized` 文本角色） |
| `flutter_keyboard_controller` | ^1.0.4 | 通过 `CADisplayLink`/`NotificationCenter` 逐帧提供键盘 `progressNotifier` |
| `dynamic_color` | ^1.7.0 | 读取系统壁纸 `CorePalette`（Android 12+），iOS 自动优雅回退 |
| `m3_expressive` | ^1.0.0 | `M3LoadingIndicator`、`M3ShapeMorphPainter` 形状变形原语 |
| `m3e_core` | ^1.1.0 | Expressive 排版语汇 `M3ETypography.emphasized` 等 |
| `google_fonts` | ^6.2.0 | 加载随包内置的 **Roboto Flex** 可变字体 |
| `audioplayers` | ^6.7.0 | 低延迟播放 WAV 交互音效 |
| `material_color_utilities` | ^0.13.0 | 将壁纸 `CorePalette` 转为完整 `ColorScheme` |

字体 `RobotoFlex-Regular.ttf`（OFL 许可，`assets/google_fonts/OFL.txt`）与 9 个音效 WAV（`assets/audio/`）均已随仓库内置，运行时不访问网络。

### 运行到 iOS 模拟器

```bash
flutter pub get
cd ios && pod install && cd ..
open -a Simulator            # 或 xcrun simctl boot "iPhone 16 Pro"
flutter devices              # 确认模拟器已列出
flutter run -d "iPhone 16 Pro"
```

### 运行到 iOS 真机

1. 用 Xcode 打开 `ios/Runner.xcworkspace`；
2. 选中 `Runner` → `Signing & Capabilities`，选择你的 Team，并把 Bundle Identifier 改为自己的（默认 `com.example.auroraAi`）；
3. 真机开启开发者模式并信任证书；
4. `flutter run --release -d <设备名>`（真机首次安装需在「设置 → 通用 → VPN 与设备管理」信任开发者证书）。

应用显示名已在 `ios/Runner/Info.plist` 中设为 **Aurora**。

### 应用图标

- 主稿：`assets/icon/app_icon.png`（1024×1024，由当前主题的 `primary → lerp(primary, tertiary, 0.72)` 渐变叠加极光高光、深色暗角、轨道细环、轨道弧与四角星芒绘制，与界面内 `AuroraMark` 同一视觉语言，零外部素材）。
- 已导出到各平台：
  - iOS：`ios/Runner/Assets.xcassets/AppIcon.appiconset/` 下 15 个尺寸（20/29/40/60/76/83.5 pt × 1x/2x/3x 与 1024 营销图，全部 RGB 无透明通道，由系统自动套用圆角遮罩）；
  - Android：`android/app/src/main/res/mipmap-*/ic_launcher.png`（48–192px 圆角图标）；
  - Web：`web/icons/Icon-192|512.png`、`Icon-maskable-192|512.png`、`web/favicon.png`（64px）。
- 更换品牌色后：重新以新配色渲染 1024 主稿并覆盖 `assets/icon/app_icon.png`，再按上述尺寸导出即可。

### 打包 IPA（需要 macOS + Xcode）

本仓库在 Linux 环境开发，只能生成图标与 Dart 侧代码，**无法交叉编译 iOS 二进制**；请在 Mac 上执行：

```bash
flutter pub get
cd ios && pod install && cd ..

# 方式 A：带签名（需在 Xcode 中为 Runner 选择 Team；免费个人 Team 也可装到自己的设备）
flutter build ipa --release
# 产物：build/ios/ipa/aurora_ai.ipa，可直接用 Xcode Organizer / Apple Configurator 安装

# 方式 B：未签名（用于企业签名 / 自签重签 / TrollStore 等）
flutter build ios --release --no-codesign
mkdir -p Payload && cp -R build/ios/iphoneos/Runner.app Payload/
zip -qr aurora_ai-unsigned.ipa Payload && rm -rf Payload
```

> `flutter build ipa` 首次运行前必须在 Xcode 的 `Runner → Signing & Capabilities` 里选定 Team 并把 Bundle Identifier 改成自己的（默认 `com.example.auroraAi`）。

### 无 iOS 设备时的预览

```bash
flutter run -d chrome        # 或 macOS / Linux 桌面 / Android 模拟器
```

桌面与 Web 上没有系统软键盘，请使用下文的「合成键盘预览」观察完整的键盘显现动画。

---

## 2. 界面与设计语言

### 2.1 色彩（Material 3 Color Roles）

- 色彩来源：`lib/theme/expressive_color_schemes.dart`
  - 启动时先使用品牌种子 `ExpressiveSeed.aurora` 通过 `ColorScheme.fromSeed(dynamicSchemeVariant: DynamicSchemeVariant.expressive, contrastLevel: 0.1)` 生成完整的浅色/深色方案，保证首帧就有完整主题；
  - 平台提供壁纸 `CorePalette` 时（Android 12+），`DynamicColorPlugin.getCorePalette()` → `Scheme.light/darkFromCorePalette` → `ColorScheme.fromSeed` 补全所有 `surfaceContainer*`、`fixed*` 角色后替换。
  - iOS 不向第三方开放壁纸取色，自动使用品牌种子；设置面板会如实标注「品牌色板」。
- 层次：不使用阴影，只用 `surface → surfaceContainerLow → surfaceContainer → surfaceContainerHigh → surfaceContainerHighest` 的 tonal 阶梯。
- 具体角色分配：AI 气泡 `surfaceContainerHigh / onSurface`，用户气泡 `primaryContainer / onPrimaryContainer`，输入区底座 `surfaceContainerHighest + outline`。
- 代码中唯一的颜色字面量在 `lib/theme/expressive_seed.dart`（仅喂给 `fromSeed`），其余全部通过 `Theme.of(context).colorScheme` 获取。

### 2.2 形状（Expressive Shape Theme）

`lib/theme/expressive_shapes.dart` 定义并注册为 `ThemeExtension`，可用 `context.shapes` 读取：

| Token | 半径 | 典型使用 |
|---|---|---|
| `small` | 8 | 芯片、紧凑控件 |
| `medium` | 16 | 消息气泡、卡片 |
| `large` | 24 | 小面板、分段控件 |
| `extraLarge` | 28 | 菜单、悬浮面板 |
| `extraLargeIncreased` | 32 | 输入区底座、底部面板、顶栏 |
| `extraExtraLarge` | 48 | 英雄容器 / 全圆角输入框 |
| `full` | 999 | 胶囊 |

形状变形：发送按钮在按压时由 16dp 圆角方形弹簧变形为圆形（`ExpressiveShapeTheme.buttonRadius`）；流式输出光标与「思考中」指示器由 `m3_expressive` 的 `M3ShapeMorphPainter`（circle ↔ gem）与 `M3LoadingIndicator` 持续变形。

### 2.3 动效（弹簧物理）

`lib/animations/expressive_springs.dart` 定义 `SpringSpec(stiffness, dampingRatio, mass)`，并按 `c = 2ζ√(km)` 转换为 Flutter 的 `SpringDescription`：

| Token | k | ζ | 用途 |
|---|---|---|---|
| `ExpressiveSprings.spatial()` | 380 | 0.72 | 标准空间位移、形状、缩放（可见过冲） |
| `ExpressiveSprings.effects()` | 500 | 1.0 | 颜色、透明度（零回弹） |
| `keyboardReveal()` | 420 | 0.68 | 键盘呼出时输入区「涌出」 |
| `listFollow()` | 380 | 0.85 | 消息列表跟随键盘（更稳，形成层次） |
| `press()` / `pressRelease()` | 620/0.55、520/0.50 | 按压收缩 0.96 与回弹过冲 |
| `squish()` | 520 | 0.62 | 相邻按钮被挤压（neighbor squish） |
| `scrollGlide()` | 300 | 0.92 | 自动滚动到底部 |

`SpringValueController`（`lib/animations/spring_value_controller.dart`）封装 `AnimationController.unbounded`，在重定向目标时保留当前速度，因此动画可随时被打断/接管而不会出现折角，且只通知自身监听者，不会触发上层重建。所有可交互组件（`ExpressivePressable`）按压时缩放到 0.96，松手用 `pressRelease` 回弹到 1.0 并带轻微过冲。

### 2.4 排版

`lib/theme/expressive_typography.dart`：

- 字体：**Roboto Flex**（随包内置，`allowRuntimeFetching = false` 禁止运行时联网），中文回退 `PingFang SC → Noto Sans CJK SC → Roboto`；
- 30 个角色：15 个基础角色 + 15 个 `*Emphasized` 角色（`displayLargeEmphasized` 等）。Emphasized 标题 w760–w860、字距更紧，关键操作标签 w780；
- 每个样式都写入 `wght / opsz / GRAD / wdth` 可变轴，顶栏字标 “Aurora” 在脉冲时沿 `wght 690→840`、`wdth 94→108` 做可变字体动画。

### 2.5 组件

- **FloatingComposer**（`lib/widgets/floating_composer.dart`）：filled `TextField`、全圆角、无 active indicator；圆角方形发送按钮按压时形状变圆并切换到停止图标；左侧 `+` 打开灵感面板；整体位于 `surfaceContainerHighest` 圆角 32 容器中带 `outline` 细边框。
- **FloatingToolbar**（`lib/widgets/floating_toolbar.dart`）：胶囊悬浮模式切换（灵感 / 深思 / 速答），选中芯片以弹簧填充渐变、圆角 14→23 变形，入场带弹簧与延迟。
- **NeighborSquish**：`+` 与发送按钮互为邻居，按下其一另一个压到 0.92，松开弹回。
- **MessageBubble**：AI 气泡圆角 16 + `surfaceContainerHigh`，用户气泡 `primaryContainer`；入场从底部 28–30px 弹簧滑入 + 0.90→1.0 缩放过冲；带复制 / 重生成 / 点赞页脚与时间戳。
- **RichMessageText**：轻量 Markdown 渲染（`## / ### / - / > / ✦ / **bold**`），流式输出时在末尾挂 `StreamingCursor`（`M3ShapeMorphPainter` 形状变形光标）。
- **FlexibleTopAppBar**：随滚动在 102dp 大字标与 58dp 磨砂胶囊之间弹簧折叠；三个圆形操作（音效开关、设置、新对话）。
- **AuroraBackdrop**：由 `primaryContainer / tertiaryContainer / secondaryContainer` 构成的 tonal 光斑、轨道环与点阵背景，独立 `CustomPainter` 重绘，不驱动业务组件重建。

---

## 3. 键盘呼出动画（核心）

### 3.1 效果

点击输入框、iOS 键盘弹出的瞬间：

1. 底部输入区（模式工具栏 + 输入框）从底部安全区上方**弹性涌出**并停在键盘上沿（仅留 8px 呼吸间距）；
2. 位移使用 `k = 420, ζ = 0.68` 的空间弹簧，越过目标约 5% 后再回弹停稳；
3. 同时缩放 0.92 → 1.0（同一空间弹簧，允许略微冲过 1.0），透明度 0.92 → 1.0（效果弹簧 `ζ = 1.0`，绝不过冲）；
4. 聊天消息列表同步上移，但使用更稳的 `k = 380, ζ = 0.85` 弹簧——输入区「涌」得更快，列表「跟」得更稳，形成层次；
5. 键盘收起时按同一物理反向回落。

### 3.2 数据流与实现

```
main.dart
  └─ KeyboardProvider(dismissBehavior: KeyboardDismissBehavior.onTapAndDrag)  ← 必须位于 MaterialApp 之上
       └─ MaterialApp
            └─ ChatScreen
                 ├─ didChangeDependencies: context.keyboardOrNull → KeyboardRevealBridge.attach()
                 │     KeyboardAnimation.progressNotifier (CADisplayLink 逐帧 0→1)
                 │        └─ KeyboardRevealBridge → progress / extent / visible 三个 ValueNotifier
                 │
                 ├─ KeyboardRevealContainer(keyboardProgress, keyboardExtent)   （输入区，lib/widgets/）
                 │     三路独立弹簧：
                 │       位移    spatial  k 420, ζ 0.68  → translate -p·extent
                 │       缩放入场 spatial  k 420, ζ 0.68  → scale 0.92 → 1.0（不 clamp，允许过冲）
                 │       透明度  effects  k 500, ζ 1.0   → opacity 0.92 → 1.0 与底部安全区 padding 收缩
                 │
                 ├─ KeyboardLiftTransform(progress, extent)                    （消息列表，lib/animations/）
                 │     listFollow  k 380, ζ 0.85 → translate -p·extent
                 │
                 └─ 预览模式：KeyboardPreviewController → FakeKeyboard          （lib/services/、lib/widgets/）
```

关键点：

- `KeyboardRevealContainer` 是独立封装的可复用 widget（`lib/widgets/keyboard_reveal_container.dart`），只需传入 `child`、`keyboardProgress`、`keyboardExtent`，输出弹簧位移 + 透明度 + 缩放 + 安全区 padding。
- **安全区**：键盘隐藏时底部 padding 读取并缓存 `MediaQuery.paddingOf(context).bottom`（随后叠加 8px 间隙）；键盘弹起时该 padding 随效果弹簧收缩到 0，位移由空间弹簧补上键盘高度；键盘收起完成后重新采用安全区值。
- **重建隔离**：
  - `Scaffold(resizeToAvoidBottomInset: false)`，全程不使用 `MediaQuery.viewInsetsOf` 做动画、不使用 `AnimatedContainer` 配 `viewInsets`；
  - `ChatScreen` 只读稳定的 `MediaQuery.viewPaddingOf`，键盘动画期间自身不重建；
  - `KeyboardRevealContainer` / `KeyboardLiftTransform` 内部 `AnimatedBuilder` 仅重绘各自的 `Transform` / `Opacity` 包装层，`child` 通过 `AnimatedBuilder.child` 透传，逐帧键盘 tick 不会重建输入区、消息列表项或整棵树（测试 `keyboard_reveal_test.dart` 断言子组件构建次数始终为 1）；
  - 底部工具栏、发送按钮、消息列表各自只监听自己的 `ValueNotifier`（`modeNotifier`、`generatingNotifier`、控制器通知）。
- **iOS 适配**：`KeyboardProvider` 位于 `MaterialApp` 之上；`dismissBehavior: KeyboardDismissBehavior.onTapAndDrag` 支持点击空白与下滑交互式收起；iOS 端插件通过 `CADisplayLink` 逐帧上报进度，而不是等待键盘动画结束后的单次 `viewInsets` 跳变。

### 3.3 调试键盘动画

由于模拟器/桌面/Web 不一定弹出真实软键盘，项目内置了**合成键盘预览**和**慢放**，用于逐帧观察弹簧过冲与层次：

1. **开启合成键盘预览**（Debug 构建默认可用；Release/Profile 构建需加编译开关）：
   - 在 App 中点击顶栏的滑杆按钮（`Icons.tune_rounded`）打开「外观与声音」设置，底部「动效调试 → 键盘动效预览」开关拨到开；
   - 或运行时指定：`flutter run --dart-define=AURORA_KEYBOARD_PREVIEW=true`。
   - 开启后屏幕底部出现一个与系统键盘时间线一致的合成键盘（`KeyboardPreviewController`：380ms 弹出、300ms 收起、`easeOutCubic/EaseInCubic`），并驱动与真实键盘完全相同的 `progress / extent` 通道；此时输入框为只读，点击键盘右上角「收起」按钮或再次进入设置关闭开关即可结束预览。
   - 预览同时演示消息列表上移、输入区弹簧涌出、形变光标与底部安全区收缩。
2. **慢放动画**：同一面板的「慢放」分段提供 `1× / 0.5× / 0.25×`，通过 `timeDilation` 全局放慢所有弹簧与系统动画，便于观察：
   - 输入区位移越过目标约 5% 的过冲与回弹；
   - 缩放短暂超过 1.0（约 1.004）后回稳；
   - 透明度单调逼近 1.0、没有任何回弹；
   - 输入区先到、消息列表稍慢跟随的层次关系。
   退出预览时 `timeDilation` 自动恢复 1.0。
3. **真机/模拟器上观察真实键盘**：
   - 使用 Debug 模式运行 `flutter run`，在 DevTools 的 **Performance** 页录制键盘弹出过程，确认没有整树级重建；
   - 打开 `debugPaintSizeEnabled` 或用 Flutter Inspector 选中 `KeyboardRevealContainer`，开启 **Slow Animations** 同样可放慢真实键盘动画；
   - 在输入框获得焦点时观察控制台，`SoundService` 会在键盘开始弹出时播放 `rise` 音效、收起后播放 `settle` 音效（可在设置中关闭音效）。
4. **自动化测试**：`test/keyboard_reveal_test.dart` 用可控 `ValueNotifier` 模拟逐帧键盘进度，断言位移过冲超过键盘高度、缩放峰值 > 1.002、透明度峰值 ≤ 1.0、最终贴合键盘上沿且子组件零重建；`test/springs_test.dart` 对弹簧参数与过冲幅度做数值验证。

---

## 4. 目录结构

```
assets/
└── icon/app_icon.png               # 1024 应用图标主稿（不打包进 App）

lib/
├── main.dart                       # 入口：KeyboardProvider > AppScope > MaterialApp
├── animations/
│   ├── expressive_springs.dart     # SpringSpec + ExpressiveSprings.spatial()/effects() 等 token
│   ├── spring_value_controller.dart# 保留速度重定向的弹簧 ValueListenable
│   ├── expressive_entrance.dart    # 一次性弹簧入场（位移+缩放+透明度+延迟）
│   └── keyboard_lift_transform.dart# 消息列表跟随键盘（0.85 阻尼）
├── models/
│   ├── ai_mode.dart                # 灵感 / 深思 / 速答 三种模式
│   ├── chat_message.dart           # 消息与流式状态
│   └── suggestion.dart             # 欢迎页灵感卡片
├── screens/
│   ├── chat_screen.dart            # 单页对话；Stack 布局 + 键盘桥接 + 预览
│   └── settings_sheet.dart         # 外观/声音/动效调试底部面板
├── services/
│   ├── ai_service.dart             # 抽象接口（替换为真实后端即可接活）
│   ├── demo_ai_service.dart        # 本地脚本化流式演示引擎
│   ├── chat_controller.dart        # 会话状态机、流式订阅、停止/重生成/点赞
│   ├── app_controller.dart         # 主题模式、声音/触感开关与 AppScope
│   ├── keyboard_reveal_bridge.dart # KeyboardAnimation → progress/extent notifier
│   ├── keyboard_preview_controller.dart # 合成键盘时间线
│   ├── sound_service.dart          # 每音效独立低延迟播放器，失败静默降级
│   └── aurora_haptics.dart         # 触感封装与总开关
├── theme/
│   ├── expressive_seed.dart        # 唯一品牌种子色
│   ├── expressive_color_schemes.dart # 壁纸 CorePalette → 完整浅/深 ColorScheme
│   ├── expressive_typography.dart  # Roboto Flex 30 角色可变排版
│   ├── expressive_shapes.dart      # 形状 token 扩展
│   └── expressive_theme.dart       # ThemeData 装配 + context.shapes/texts
└── widgets/
    ├── aurora_backdrop.dart        # tonal 光斑背景（独立重绘）
    ├── aurora_mark.dart            # 品牌标记
    ├── expressive_pressable.dart   # 弹簧按压反馈（0.96→1.0 过冲）
    ├── neighbor_squish.dart        # 相邻按钮挤压
    ├── flexible_top_app_bar.dart   # 随滚动折叠的顶栏 + 可变字标脉冲
    ├── floating_toolbar.dart       # 底部模式悬浮工具栏
    ├── floating_composer.dart      # 输入区 + 形状变形发送按钮
    ├── keyboard_reveal_container.dart # 键盘显现动画容器（位移+透明度+缩放）
    ├── fake_keyboard.dart          # 合成键盘
    ├── message_list_view.dart      # 列表、跟随滚动、灵感卡片插入
    ├── message_bubble.dart         # 气泡 + 页脚操作 + 思考态
    ├── rich_message_text.dart      # 轻量 Markdown 渲染 + 流式光标
    ├── streaming_cursor.dart       # M3 形状变形光标
    ├── prompt_ideas_sheet.dart     # `+` 灵感面板
    ├── measure_size.dart           # 测量底部集群高度（支持多行输入）
    └── suggestion_deck.dart        # 欢迎页 2×2 灵感卡
```

---

## 5. 音效与触感

- 音效由 Python 合成并内置为 WAV，映射关系见 `lib/services/sound_service.dart` 的 `SoundCue`：
  `tap / toggle / send / receive / tick / complete / rise / settle / error`。
- `SoundService` 为每个音效维护一个独立 `AudioPlayer`（`PlayerMode.lowLatency`），iOS 使用 `respectSilence: true` 的 ambient 会话，跟随静音键；`tick` 限流 68ms，避免流式输出时过于密集。
- 所有平台调用都包裹异常处理：在没有音频插件的环境（单元测试、部分桌面）自动静默，不影响交互。
- 顶栏左侧音量按钮与设置面板中的「界面音效 / 触感反馈」可分别开关音效与 `HapticFeedback`。

---

## 6. 自定义与接入真实模型

### 更换品牌色

编辑 `lib/theme/expressive_seed.dart` 中的 `ExpressiveSeed.aurora`。所有角色、tonal 容器与状态色都会由 `ColorScheme.fromSeed` 自动派生，无需改动任何组件。

### 接入真实 AI 后端

1. 实现 `lib/services/ai_service.dart` 中的接口：

   ```dart
   class MyAiService implements AiService {
     @override
     Stream<String> streamReply(AiReplyRequest request) async* {
       // 调用你的 SSE / WebSocket / gRPC 接口，按增量 yield 文本
       // request.prompt、request.mode、request.history 均已提供
     }
   }
   ```

2. 在 `lib/main.dart` 把 `ChatScreen(aiService: DemoAiService())` 换成你的实现即可；流式增量、停止、重生成、错误文案与音效由 `ChatController` 统一处理，界面无需改动。

---

## 7. 测试与静态检查

```bash
flutter analyze
flutter test
```

测试覆盖（共 29 项）：

| 文件 | 覆盖内容 |
|---|---|
| `test/theme_test.dart` | 浅/深色方案完整性、surface 阶梯区分度、对比度、30 个排版角色与 Emphasized 权重/可变轴、形状 token 与按钮形变、主题装配 |
| `test/springs_test.dart` | 弹簧 token 数值、空间弹簧过冲 / 效果弹簧零回弹、`SpringValueController` 速度保持、`KeyboardPreviewController` 时间线 |
| `test/keyboard_reveal_test.dart` | 静止态安全区与缩放/透明度、键盘弹起时的位移过冲、缩放冲过 1.0、透明度不过冲、最终贴合键盘上沿、收起复位、逐帧进度下连续跟随、**child 零重建** |
| `test/chat_controller_test.dart` | 流式增量、空白/并发发送、停止保留片段、错误与空流回退、重生成、模式透传、新对话取消旧流、点赞 |
| `test/demo_ai_service_test.dart` | 分块输出、脚本路由与确定性 |
| `test/widget_test.dart` | 冷启动进入对话页、欢迎灵感卡、输入发送后按钮切换为停止并能完成回复 |

> 组件测试中通过 `SoundService.instance.enabled = false` 关闭音频，并为 `flutter_keyboard_controller` 的平台通道设置空桩（`flutter_tester` 中没有对应原生插件）。

---

## 8. GitHub Actions：macOS 构建工作流

`.github/workflows/ios.yml` 在 GitHub 托管的 macOS Runner 上自动构建 iOS 产物，无需本地 Mac：

| Job | Runner | 触发时机 | 说明 |
|---|---|---|---|
| `analyze-and-test` | `ubuntu-latest` | push `main` / PR / tag / 手动 | `flutter analyze` + `flutter test`，快速反馈 |
| `build-ios` | `macos-15` | 同上 | 始终产出未签名 IPA（Artifact `aurora_ai-unsigned-ipa`）；配置签名 Secrets 后额外产出已签名 IPA（Artifact `aurora_ai-signed-ipa`） |
| `release` | `ubuntu-latest` | 推送 `v*` 标签 | 创建同名 GitHub Release 并附上本次构建的 IPA |

工作流通过 `subosito/flutter-action@v2` 安装并缓存 `FLUTTER_VERSION: 3.50.3`。

### 下载 IPA

1. 打开仓库 **Actions → iOS CI & IPA → 最新一次 `main` 构建**；
2. 页面底部 **Artifacts** 下载 `aurora_ai-unsigned-ipa`（zip 解压即 `.ipa`）；
3. 未签名 IPA 可用自签工具重签安装，或在 Mac 上用 Xcode 重新签名（见上一节方式 A）。

### 发布 Release

```bash
git tag v1.0.0 && git push origin v1.0.0
```

`release` job 会把本次 `dist/*.ipa` 上传到 `v1.0.0` 的 Release 附件。

### 可选：CI 直接产出已签名 IPA（Secrets）

在仓库 **Settings → Secrets and variables → Actions** 添加以下 Secrets 后自动生效：

| Secret | 说明 |
|---|---|
| `IOS_CERT_P12_BASE64` | Apple Distribution 证书 `.p12` 的 Base64（`base64 -w0 cert.p12`，单行） |
| `IOS_CERT_PASSWORD` | `.p12` 导出密码 |
| `IOS_PROVISIONING_PROFILE_BASE64` | 与 Bundle ID 匹配的 `.mobileprovision` 的 Base64（`base64 -w0 profile.mobileprovision`，单行） |
| `IOS_PROVISIONING_PROFILE_NAME` | 描述文件名称（Xcode 中显示的名字 / `PROVISIONING_PROFILE_SPECIFIER`） |
| `IOS_TEAM_ID` | Apple Developer Team ID |
| `IOS_KEYCHAIN_PASSWORD` | 任意随机字符串，用作 CI 临时 keychain 密码 |

脚本 `.github/scripts/build_signed_ipa.sh` 会把证书导入临时 keychain、安装描述文件，执行 `xcodebuild archive` 并按 `ExportOptions.plist` 导出 `dist/aurora_ai-signed.ipa`。手动触发（`workflow_dispatch`）时可选择 `export_method`：`ad-hoc` / `development` / `app-store-connect` / `enterprise`。

> - Bundle ID 默认是 `com.example.auroraAi`，必须与证书/描述文件一致（修改 `ios/Runner.xcodeproj/project.pbxproj` 中三处 `PRODUCT_BUNDLE_IDENTIFIER`）。
> - 私有仓库的 macOS Runner 按 10 倍分钟数计费（公开仓库免费）；`timeout-minutes: 45` 已设上限。

---

## 9. 说明与已知限制

- **动态取色**：`dynamic_color` 的壁纸取色仅 Android 12+ 生效；iOS 按平台限制使用品牌种子方案，设置面板会显示当前来源。
- **Material 3 包结构**：本项目面向 Flutter 3.47+，Material 组件来自 `material_ui`；`flutter_localizations` 的本地化委托亦使用 `material_ui` 导出的 `GlobalMaterialLocalizations`。
- **Roboto Flex**：拉丁字符使用内置的 Roboto Flex 可变字体并启用 `wght / opsz / GRAD / wdth` 轴动画；中文自动回退到系统的 PingFang SC（iOS）或 Noto Sans CJK。
- **字体与音效素材**：`assets/google_fonts/RobotoFlex-Regular.ttf` 来自 Google Fonts 仓库（OFL 1.1，许可文本随附）；音效为脚本合成的原创 WAV，无第三方版权素材。
- **`timeDilation`**：慢放仅用于调试；退出键盘预览或销毁 `ChatScreen` 时都会重置为 `1.0`。
