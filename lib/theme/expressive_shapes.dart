import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Shape tokens used across Aurora.
///
/// Material 3 Expressive communicates hierarchy through shape and tonal
/// surface rather than shadows. Radii below map to the tokens in the brief:
///
/// | Token | Value | Typical use |
/// |---|---|---|
/// | `small` | 8 | chips, compact controls, badges |
/// | `medium` | 16 | message bubbles, cards |
/// | `large` | 24 | small sheets, segmented containers |
/// | `extraLarge` | 28 | menus, floating sheets |
/// | `extraLargeIncreased` | 32 | composer dock, bottom sheet, top bar |
/// | `extraExtraLarge` | 48 | hero / onboarding containers |
///
/// It is installed in [ThemeData.extensions] so any widget can read it with
/// `Theme.of(context).extension<ExpressiveShapeTheme>()`.
@immutable
class ExpressiveShapeTheme extends ThemeExtension<ExpressiveShapeTheme> {
  const ExpressiveShapeTheme({
    this.extraSmall = 4,
    this.small = 8,
    this.medium = 16,
    this.large = 24,
    this.extraLarge = 28,
    this.extraLargeIncreased = 32,
    this.extraExtraLarge = 48,
    this.full = 999,
  });

  final double extraSmall;
  final double small;
  final double medium;
  final double large;
  final double extraLarge;
  final double extraLargeIncreased;
  final double extraExtraLarge;
  final double full;

  /// Message bubbles and cards: 16dp.
  double get bubbleRadius => medium;
  double get cardRadius => medium;

  /// Chips, badges and small controls: 8dp.
  double get chipRadius => small;

  /// Input dock, compact toolbar and bottom sheet: 32dp.
  double get composerRadius => extraLargeIncreased;
  double get sheetRadius => extraLargeIncreased;
  double get topBarRadius => extraLargeIncreased;

  /// Large hero / empty-state vessel: 48dp.
  double get heroRadius => extraExtraLarge;

  /// Fully rounded capsule (M3 full shape).
  double get pillRadius => full;

  BorderRadius get bubble => BorderRadius.circular(bubbleRadius);
  BorderRadius get chip => BorderRadius.circular(chipRadius);
  BorderRadius get card => BorderRadius.circular(cardRadius);
  BorderRadius get composer => BorderRadius.circular(composerRadius);
  BorderRadius get sheet => BorderRadius.circular(sheetRadius);
  BorderRadius get hero => BorderRadius.circular(heroRadius);
  BorderRadius get pill => BorderRadius.circular(pillRadius);

  /// Interpolates a [Radius] between a rounded rectangle and a circle for a
  /// 48dp control. Used by shape-morphing buttons.
  static double buttonRadius(double morph, {double square = 16, double size = 48}) {
    return square + ((size / 2) - square) * morph.clamp(0.0, 1.0);
  }

  @override
  ExpressiveShapeTheme copyWith({
    double? extraSmall,
    double? small,
    double? medium,
    double? large,
    double? extraLarge,
    double? extraLargeIncreased,
    double? extraExtraLarge,
    double? full,
  }) {
    return ExpressiveShapeTheme(
      extraSmall: extraSmall ?? this.extraSmall,
      small: small ?? this.small,
      medium: medium ?? this.medium,
      large: large ?? this.large,
      extraLarge: extraLarge ?? this.extraLarge,
      extraLargeIncreased: extraLargeIncreased ?? this.extraLargeIncreased,
      extraExtraLarge: extraExtraLarge ?? this.extraExtraLarge,
      full: full ?? this.full,
    );
  }

  @override
  ExpressiveShapeTheme lerp(ThemeExtension<ExpressiveShapeTheme>? other, double t) {
    if (other is! ExpressiveShapeTheme) return this;
    return ExpressiveShapeTheme(
      extraSmall: lerpDouble(extraSmall, other.extraSmall, t)!,
      small: lerpDouble(small, other.small, t)!,
      medium: lerpDouble(medium, other.medium, t)!,
      large: lerpDouble(large, other.large, t)!,
      extraLarge: lerpDouble(extraLarge, other.extraLarge, t)!,
      extraLargeIncreased: lerpDouble(
        extraLargeIncreased,
        other.extraLargeIncreased,
        t,
      )!,
      extraExtraLarge: lerpDouble(extraExtraLarge, other.extraExtraLarge, t)!,
      full: lerpDouble(full, other.full, t)!,
    );
  }
}
