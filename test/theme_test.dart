import 'dart:math' as math;

import 'package:aurora_ai/theme/expressive_color_schemes.dart';
import 'package:aurora_ai/theme/expressive_shapes.dart';
import 'package:aurora_ai/theme/expressive_theme.dart';
import 'package:aurora_ai/theme/expressive_typography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Reads a variable-font axis value from a [TextStyle].
double _axis(TextStyle? style, String axis) {
  final FontVariation variation = style!.fontVariations!.firstWhere(
    (FontVariation v) => v.axis == axis,
  );
  return variation.value;
}

double _contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = math.max(la, lb);
  final double lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ExpressiveColorSchemes', () {
    final ExpressivePalette palette = ExpressiveColorSchemes.fallback();

    test('exposes complete light and dark expressive schemes', () {
      expect(palette.light.brightness, Brightness.light);
      expect(palette.dark.brightness, Brightness.dark);

      for (final ColorScheme scheme in <ColorScheme>[
        palette.light,
        palette.dark,
      ]) {
        // Core tonal roles are all present and meaningfully distinct.
        expect(scheme.primary, isNot(equals(scheme.primaryContainer)));
        expect(scheme.secondaryContainer, isNot(equals(scheme.primary)));
        expect(scheme.tertiaryContainer, isNot(equals(scheme.secondary)));

        // The surface container ladder is the only elevation cue (no shadows),
        // so every step must be its own tonal role.
        final List<Color> ladder = <Color>[
          scheme.surface,
          scheme.surfaceContainerLow,
          scheme.surfaceContainer,
          scheme.surfaceContainerHigh,
          scheme.surfaceContainerHighest,
        ];
        expect(ladder.toSet().length, 5, reason: 'surface ladder must be distinct');

        // Expressive contrast: text roles stay legible on their containers.
        expect(_contrast(scheme.onPrimary, scheme.primary), greaterThan(4.5));
        expect(_contrast(scheme.onPrimaryContainer, scheme.primaryContainer), greaterThan(4.5));
        expect(_contrast(scheme.onSurface, scheme.surface), greaterThan(4.5));
        expect(
          _contrast(scheme.onSurfaceVariant, scheme.surfaceContainerHighest),
          greaterThan(4.5),
        );
      }
    });

    test('wallpaper palette conversion fills every role', () {
      // Building a scheme from a seed exercises the same code path as the
      // dynamic_color CorePalette conversion without needing Android.
      for (final Brightness brightness in Brightness.values) {
        final ColorScheme scheme = ColorScheme.fromSeed(
          seedColor: palette.light.primary,
          brightness: brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.expressive,
          contrastLevel: ExpressiveColorSchemes.contrastLevel,
        );
        expect(scheme.surfaceContainerHigh, isNot(equals(scheme.surfaceContainer)));
        expect(scheme.inverseSurface, isNot(equals(scheme.surface)));
      }
    });
  });

  group('ExpressiveTypography', () {
    final ExpressivePalette palette = ExpressiveColorSchemes.fallback();
    final TextTheme light = ExpressiveTypography.textTheme(palette.light);

    test('defines all 30 roles with higher-weight emphasized variants', () {
      final Map<String, (TextStyle?, TextStyle?)> pairs =
          <String, (TextStyle?, TextStyle?)>{
            'displayLarge': (light.displayLarge, light.displayLargeEmphasized),
            'displayMedium': (light.displayMedium, light.displayMediumEmphasized),
            'displaySmall': (light.displaySmall, light.displaySmallEmphasized),
            'headlineLarge': (light.headlineLarge, light.headlineLargeEmphasized),
            'headlineMedium': (light.headlineMedium, light.headlineMediumEmphasized),
            'headlineSmall': (light.headlineSmall, light.headlineSmallEmphasized),
            'titleLarge': (light.titleLarge, light.titleLargeEmphasized),
            'titleMedium': (light.titleMedium, light.titleMediumEmphasized),
            'titleSmall': (light.titleSmall, light.titleSmallEmphasized),
            'bodyLarge': (light.bodyLarge, light.bodyLargeEmphasized),
            'bodyMedium': (light.bodyMedium, light.bodyMediumEmphasized),
            'bodySmall': (light.bodySmall, light.bodySmallEmphasized),
            'labelLarge': (light.labelLarge, light.labelLargeEmphasized),
            'labelMedium': (light.labelMedium, light.labelMediumEmphasized),
            'labelSmall': (light.labelSmall, light.labelSmallEmphasized),
          };

      for (final MapEntry<String, (TextStyle?, TextStyle?)> entry
          in pairs.entries) {
        final (TextStyle? base, TextStyle? emphasized) = entry.value;
        expect(base, isNotNull, reason: '${entry.key} missing');
        expect(emphasized, isNotNull, reason: '${entry.key}Emphasized missing');
        expect(
          _axis(emphasized, 'wght'),
          greaterThan(_axis(base, 'wght')),
          reason: '${entry.key} emphasized must be heavier',
        );
        // Every role carries the full variable-axis set for animated weight.
        for (final String axis in <String>['wght', 'opsz', 'GRAD', 'wdth']) {
          expect(
            emphasized!.fontVariations!.any((FontVariation v) => v.axis == axis),
            isTrue,
            reason: '${entry.key}Emphasized missing axis $axis',
          );
        }
        expect(emphasized!.fontFamilyFallback, contains('PingFang SC'));
      }
    });

    test('hero and key-action emphasized roles are w700+ with tight tracking', () {
      final List<TextStyle> hero = <TextStyle>[
        light.displayLargeEmphasized!,
        light.displayMediumEmphasized!,
        light.displaySmallEmphasized!,
        light.headlineLargeEmphasized!,
        light.headlineMediumEmphasized!,
        light.headlineSmallEmphasized!,
        light.titleLargeEmphasized!,
      ];
      for (final TextStyle style in hero) {
        expect(_axis(style, 'wght'), greaterThanOrEqualTo(760));
        expect(style.letterSpacing, lessThan(0));
      }
      // Key-action labels are also pushed to w700+.
      for (final TextStyle label in <TextStyle>[
        light.labelLargeEmphasized!,
        light.labelMediumEmphasized!,
        light.labelSmallEmphasized!,
      ]) {
        expect(_axis(label, 'wght'), greaterThanOrEqualTo(760));
      }
      // Emphasized headings are tighter than their base counterparts.
      expect(
        light.headlineLargeEmphasized!.letterSpacing,
        lessThan(light.headlineLarge!.letterSpacing!),
      );
    });
  });

  group('ExpressiveShapeTheme', () {
    const ExpressiveShapeTheme shapes = ExpressiveShapeTheme();

    test('matches the Material 3 Expressive radius tokens', () {
      expect(shapes.small, 8);
      expect(shapes.medium, 16);
      expect(shapes.large, 24);
      expect(shapes.extraLargeIncreased, 32);
      expect(shapes.extraExtraLarge, 48);
      expect(shapes.bubbleRadius, 16);
      expect(shapes.chipRadius, 8);
      expect(shapes.composerRadius, 32);
      expect(shapes.heroRadius, 48);
    });

    test('morphs a 48dp button from rounded square to circle', () {
      expect(ExpressiveShapeTheme.buttonRadius(0, size: 48), 16);
      expect(ExpressiveShapeTheme.buttonRadius(1, size: 48), 24);
      expect(ExpressiveShapeTheme.buttonRadius(1, square: 15, size: 46), 23);
      expect(ExpressiveShapeTheme.buttonRadius(0.5, size: 48), closeTo(20, 0.001));
    });

    test('theme exposes the shape extension and filled text fields', () {
      final ThemeData theme = ExpressiveTheme.light();
      expect(theme.extension<ExpressiveShapeTheme>(), isNotNull);
      expect(theme.inputDecorationTheme.filled, isTrue);
      expect(theme.inputDecorationTheme.border!.borderSide, BorderSide.none);
      expect(theme.splashFactory, NoSplash.splashFactory);
    });
  });
}
