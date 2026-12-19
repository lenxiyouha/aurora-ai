// CorePalette and Scheme are the types exposed by the dynamic_color 1.x
// plugin; the deprecation notices point to a newer API that the pinned plugin
// does not return yet.
// ignore_for_file: deprecated_member_use

import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_color_utilities/material_color_utilities.dart'
    show CorePalette, Scheme;
import 'package:material_ui/material_ui.dart';

import 'expressive_seed.dart';

/// A resolved pair of light / dark Material 3 color schemes.
@immutable
class ExpressivePalette {
  const ExpressivePalette({required this.light, required this.dark});

  final ColorScheme light;
  final ColorScheme dark;
}

/// Builds complete Material 3 Expressive [ColorScheme]s.
///
/// Two sources are supported:
/// 1. **Wallpaper dynamic color** (Android 12+): a system [CorePalette] is
///    converted into full tonal schemes. iOS does not expose wallpaper colors
///    to third-party apps, so this source resolves to `null` there.
/// 2. **Brand seed**: [ColorScheme.fromSeed] with
///    [DynamicSchemeVariant.expressive] and a light contrast boost.
///
/// Every announced role — including the `surfaceContainer*` ladder and the
/// fixed / fixed-dim roles — is present because the scheme is built by
/// `ColorScheme.fromSeed` before dynamic tones are layered on top.
abstract final class ExpressiveColorSchemes {
  /// Extra contrast that keeps large tonal surfaces distinct without adding
  /// shadows (M3 Expressive relies on tonal elevation).
  static const double contrastLevel = 0.1;

  static ExpressivePalette fallback({Color seed = ExpressiveSeed.aurora}) {
    return ExpressivePalette(
      light: lightFromSeed(seed),
      dark: darkFromSeed(seed),
    );
  }

  static ColorScheme lightFromSeed(Color seed) {
    return ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      dynamicSchemeVariant: DynamicSchemeVariant.expressive,
      contrastLevel: contrastLevel,
    );
  }

  static ColorScheme darkFromSeed(Color seed) {
    return ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      dynamicSchemeVariant: DynamicSchemeVariant.expressive,
      contrastLevel: contrastLevel,
    );
  }

  /// Reads the platform wallpaper palette when available.
  ///
  /// Returns `null` on iOS, desktop, web, pre-Android 12 devices, or whenever
  /// the platform channel is unavailable. Errors are swallowed on purpose:
  /// dynamic color is an enhancement, never a prerequisite for launching.
  static Future<ExpressivePalette?> fromPlatformWallpaper() async {
    try {
      final CorePalette? core = await DynamicColorPlugin.getCorePalette();
      if (core == null) return null;
      return ExpressivePalette(
        light: fromCorePalette(core, Brightness.light),
        dark: fromCorePalette(core, Brightness.dark),
      );
    } catch (_) {
      return null;
    }
  }

  /// Converts a wallpaper [CorePalette] into a full, expressive scheme.
  ///
  /// `Scheme.*FromCorePalette` supplies the platform's tonal roles; the
  /// seed-generated scheme contributes the newer surface-container roles and
  /// fixed accents so no role is ever left unset.
  static ColorScheme fromCorePalette(CorePalette core, Brightness brightness) {
    final Scheme systemScheme = brightness == Brightness.light
        ? Scheme.lightFromCorePalette(core)
        : Scheme.darkFromCorePalette(core);

    final ColorScheme base = ColorScheme.fromSeed(
      seedColor: Color(systemScheme.primary),
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.expressive,
      contrastLevel: contrastLevel,
    );

    return base.copyWith(
      primary: Color(systemScheme.primary),
      onPrimary: Color(systemScheme.onPrimary),
      primaryContainer: Color(systemScheme.primaryContainer),
      onPrimaryContainer: Color(systemScheme.onPrimaryContainer),
      secondary: Color(systemScheme.secondary),
      onSecondary: Color(systemScheme.onSecondary),
      secondaryContainer: Color(systemScheme.secondaryContainer),
      onSecondaryContainer: Color(systemScheme.onSecondaryContainer),
      tertiary: Color(systemScheme.tertiary),
      onTertiary: Color(systemScheme.onTertiary),
      tertiaryContainer: Color(systemScheme.tertiaryContainer),
      onTertiaryContainer: Color(systemScheme.onTertiaryContainer),
      error: Color(systemScheme.error),
      onError: Color(systemScheme.onError),
      errorContainer: Color(systemScheme.errorContainer),
      onErrorContainer: Color(systemScheme.onErrorContainer),
      outline: Color(systemScheme.outline),
      outlineVariant: Color(systemScheme.outlineVariant),
      surface: Color(systemScheme.surface),
      onSurface: Color(systemScheme.onSurface),
      surfaceDim: Color(systemScheme.surface),
      onSurfaceVariant: Color(systemScheme.onSurfaceVariant),
      inverseSurface: Color(systemScheme.inverseSurface),
      onInverseSurface: Color(systemScheme.inverseOnSurface),
      inversePrimary: Color(systemScheme.inversePrimary),
      shadow: Color(systemScheme.shadow),
      scrim: Color(systemScheme.scrim),
      surfaceTint: Color(systemScheme.primary),
    );
  }
}
