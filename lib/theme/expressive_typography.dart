import 'package:google_fonts/google_fonts.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

/// Material 3 Expressive typography for Aurora.
///
/// * Variable font: **Roboto Flex** (bundled under `assets/google_fonts/`,
///   loaded through `google_fonts`). Chinese glyphs fall back to the platform
///   CJK face (PingFang SC on iOS, Noto Sans CJK elsewhere).
/// * Every role carries explicit `wght`, `opsz`, `GRAD` and `wdth` variation
///   axes so weights can be animated along the variable axis.
/// * The 15 base roles start from [M3ETypography.emphasized] (from
///   `m3e_core`), then hero/headline roles are pushed to w700+ with tighter
///   tracking as required by the Expressive brief.
/// * The 15 `*Emphasized` roles exposed by `material_ui` are populated too, so
///   Material widgets such as buttons and chips pick up Expressive emphasis
///   automatically.
abstract final class ExpressiveTypography {
  static const String fontFamily = 'RobotoFlex';

  /// Disables runtime font downloads. The variable font ships with the app.
  static void configure() {
    GoogleFonts.config.allowRuntimeFetching = false;
  }

  static FontWeight _fontWeight(double wght) {
    final int index = ((wght / 100).round() - 1).clamp(0, 8);
    return FontWeight.values[index];
  }

  static TextStyle _flex({
    required double size,
    required double lineHeight,
    required double wght,
    required double tracking,
    double grade = 0,
    double width = 100,
  }) {
    final TextStyle base = GoogleFonts.robotoFlex(
      fontSize: size,
      height: lineHeight / size,
      fontWeight: _fontWeight(wght),
      letterSpacing: tracking,
    );
    return base.copyWith(
      fontFamilyFallback: const <String>[
        'PingFang SC',
        'Noto Sans CJK SC',
        'Roboto',
        'sans-serif',
      ],
      fontVariations: <FontVariation>[
        FontVariation('wght', wght),
        FontVariation('opsz', size),
        FontVariation('GRAD', grade),
        FontVariation('wdth', width),
      ],
    );
  }

  /// Builds the full 30-role Expressive text theme (15 base + 15 emphasized).
  static TextTheme textTheme(ColorScheme scheme) {
    configure();

    // 1. Expressive base scale with explicit variable axes.
    final TextTheme base = TextTheme(
      displayLarge: _flex(size: 57, lineHeight: 64, wght: 640, tracking: -1.2, grade: 30),
      displayMedium: _flex(size: 45, lineHeight: 52, wght: 640, tracking: -0.9, grade: 30),
      displaySmall: _flex(size: 36, lineHeight: 44, wght: 650, tracking: -0.7, grade: 28),
      headlineLarge: _flex(size: 32, lineHeight: 40, wght: 680, tracking: -0.6, grade: 24),
      headlineMedium: _flex(size: 28, lineHeight: 36, wght: 680, tracking: -0.45, grade: 20),
      headlineSmall: _flex(size: 24, lineHeight: 32, wght: 680, tracking: -0.35, grade: 18),
      titleLarge: _flex(size: 22, lineHeight: 28, wght: 680, tracking: -0.25, grade: 16),
      titleMedium: _flex(size: 16, lineHeight: 24, wght: 620, tracking: -0.05, grade: 10),
      titleSmall: _flex(size: 14, lineHeight: 20, wght: 640, tracking: 0.0, grade: 8),
      bodyLarge: _flex(size: 16, lineHeight: 24, wght: 450, tracking: 0.1, width: 102),
      bodyMedium: _flex(size: 14, lineHeight: 20, wght: 460, tracking: 0.15, width: 102),
      bodySmall: _flex(size: 12, lineHeight: 16, wght: 500, tracking: 0.2, width: 102),
      labelLarge: _flex(size: 14, lineHeight: 20, wght: 680, tracking: 0.05, grade: 10),
      labelMedium: _flex(size: 12, lineHeight: 16, wght: 680, tracking: 0.18, grade: 8),
      labelSmall: _flex(size: 11, lineHeight: 16, wght: 700, tracking: 0.32, grade: 8),
    );

    // 2. Let m3e_core align the scale to the Expressive spec first.
    final TextTheme normalized = M3ETypography.emphasized(base, rond: 0);

    // 3. Hero and key-action roles: heavier (w700+) and tighter tracking.
    TextStyle emphasize(TextStyle? source, double wght, double tracking) {
      final TextStyle style = source ?? const TextStyle();
      return style.copyWith(
        fontWeight: _fontWeight(wght),
        letterSpacing: tracking,
        fontVariations: <FontVariation>[
          FontVariation('wght', wght),
          FontVariation('opsz', style.fontSize ?? 16),
          FontVariation('GRAD', 36),
          const FontVariation('wdth', 104),
        ],
      );
    }

    final TextTheme full = normalized.copyWith(
      // Base scale overrides that keep headings confident.
      displayLarge: emphasize(normalized.displayLarge, 760, -1.6),
      displayMedium: emphasize(normalized.displayMedium, 760, -1.2),
      displaySmall: emphasize(normalized.displaySmall, 760, -0.9),
      headlineLarge: emphasize(normalized.headlineLarge, 740, -0.7),
      headlineMedium: emphasize(normalized.headlineMedium, 740, -0.55),
      headlineSmall: emphasize(normalized.headlineSmall, 720, -0.4),
      titleLarge: emphasize(normalized.titleLarge, 720, -0.28),
      titleMedium: emphasize(normalized.titleMedium, 680, -0.05),
      // Emphasized variants (used for hero text and key actions).
      displayLargeEmphasized: emphasize(normalized.displayLarge, 860, -2.2),
      displayMediumEmphasized: emphasize(normalized.displayMedium, 850, -1.8),
      displaySmallEmphasized: emphasize(normalized.displaySmall, 840, -1.4),
      headlineLargeEmphasized: emphasize(normalized.headlineLarge, 830, -1.0),
      headlineMediumEmphasized: emphasize(normalized.headlineMedium, 820, -0.8),
      headlineSmallEmphasized: emphasize(normalized.headlineSmall, 800, -0.6),
      titleLargeEmphasized: emphasize(normalized.titleLarge, 800, -0.4),
      titleMediumEmphasized: emphasize(normalized.titleMedium, 760, -0.1),
      titleSmallEmphasized: emphasize(normalized.titleSmall, 760, 0.0),
      bodyLargeEmphasized: emphasize(normalized.bodyLarge, 620, 0.0),
      bodyMediumEmphasized: emphasize(normalized.bodyMedium, 620, 0.05),
      bodySmallEmphasized: emphasize(normalized.bodySmall, 620, 0.12),
      labelLargeEmphasized: emphasize(normalized.labelLarge, 780, 0.02),
      labelMediumEmphasized: emphasize(normalized.labelMedium, 780, 0.1),
      labelSmallEmphasized: emphasize(normalized.labelSmall, 780, 0.25),
    );

    return full.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
  }

  /// Style used by [VariableWeightText] for the animated brand wordmark.
  @visibleForTesting
  static TextStyle variableBrandStyle({required double wght, required double width}) {
    return GoogleFonts.robotoFlex(fontSize: 32, height: 1.05).copyWith(
      fontWeight: _fontWeight(wght),
      letterSpacing: -0.8,
      fontVariations: <FontVariation>[
        FontVariation('wght', wght),
        const FontVariation('opsz', 40),
        const FontVariation('GRAD', 40),
        FontVariation('wdth', width),
      ],
    );
  }
}
