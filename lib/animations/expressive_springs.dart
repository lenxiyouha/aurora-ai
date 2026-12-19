import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';

/// A spring described by the physical quantities used in the Material 3
/// Expressive motion spec: stiffness (k), damping ratio (ζ) and mass (m).
///
/// Flutter's [SpringDescription] expects the *damping coefficient* `c`, not
/// the damping ratio. Passing `0.72` straight into [SpringDescription.damping]
/// would produce a nearly undamped oscillator, so [SpringSpec] converts:
///
/// ```text
/// ω₀ = √(k / m)
/// c  = 2 · ζ · √(k · m)
/// ```
///
/// With this conversion:
/// * `dampingRatio < 1` → under-damped, visible overshoot (spatial springs).
/// * `dampingRatio = 1` → critically damped, zero overshoot (effect springs).
@immutable
class SpringSpec {
  const SpringSpec({
    required this.stiffness,
    required this.dampingRatio,
    this.mass = 1.0,
  }) : assert(stiffness > 0),
       assert(dampingRatio > 0),
       assert(mass > 0);

  /// Spring constant `k`.
  final double stiffness;

  /// Damping ratio `ζ`. 1.0 is critically damped.
  final double dampingRatio;

  /// Moving mass `m`.
  final double mass;

  /// Damping coefficient `c = 2ζ√(km)` consumed by [SpringDescription].
  double get dampingCoefficient =>
      2.0 * dampingRatio * math.sqrt(stiffness * mass);

  /// Natural frequency `ω₀ = √(k/m)` in rad/s.
  double get naturalFrequency => math.sqrt(stiffness / mass);

  /// The Flutter physics description with the converted damping coefficient.
  SpringDescription get description => SpringDescription.withDampingRatio(
    mass: mass,
    stiffness: stiffness,
    ratio: dampingRatio,
  );

  /// Builds a fresh simulation that can be handed to
  /// `AnimationController.animateWith` or inspected analytically.
  SpringSimulation simulate({
    required double from,
    required double to,
    double velocity = 0.0,
  }) {
    return SpringSimulation(description, from, to, velocity);
  }

  SpringSpec copyWith({double? stiffness, double? dampingRatio, double? mass}) {
    return SpringSpec(
      stiffness: stiffness ?? this.stiffness,
      dampingRatio: dampingRatio ?? this.dampingRatio,
      mass: mass ?? this.mass,
    );
  }
}

/// Reusable spring tokens for the whole app.
///
/// Two families, never mixed:
/// * **Spatial** springs move things: position, scale, shape, list lift.
///   They are under-damped and visibly overshoot.
/// * **Effects** springs change appearance: opacity and color. They are
///   critically damped and are never allowed to bounce.
abstract final class ExpressiveSprings {
  // ── Phone defaults from the Material 3 Expressive motion spec ────────────

  static const double spatialStiffness = 380;
  static const double spatialDampingRatio = 0.72;
  static const double effectsStiffness = 500;
  static const double effectsDampingRatio = 1.0;

  /// Spatial spring: position, shape morph, scale, transitions.
  ///
  /// Defaults: `k = 380`, `ζ = 0.72`. Under-damped → lively overshoot.
  static SpringSpec spatial({
    double stiffness = spatialStiffness,
    double dampingRatio = spatialDampingRatio,
    double mass = 1.0,
  }) {
    return SpringSpec(
      stiffness: stiffness,
      dampingRatio: dampingRatio,
      mass: mass,
    );
  }

  /// Effects spring: opacity and color.
  ///
  /// Defaults: `k = 500`, `ζ = 1.0`. Critically damped → zero overshoot.
  static SpringSpec effects({
    double stiffness = effectsStiffness,
    double dampingRatio = effectsDampingRatio,
    double mass = 1.0,
  }) {
    return SpringSpec(
      stiffness: stiffness,
      dampingRatio: dampingRatio,
      mass: mass,
    );
  }

  // ── Purpose-built tokens ─────────────────────────────────────────────────

  /// Input cluster surging up from the bottom when the keyboard appears.
  /// A little more energetic than the standard spatial spring.
  static SpringSpec keyboardReveal() =>
      spatial(stiffness: 420, dampingRatio: 0.68);

  /// Message list following the keyboard. Lower energy, less overshoot than
  /// the input cluster so the two layers read as a hierarchy.
  static SpringSpec listFollow() => spatial(stiffness: 380, dampingRatio: 0.85);

  /// Quick spring for pressed feedback (scale 1.0 → 0.96 → 1.0).
  static SpringSpec press() => spatial(stiffness: 620, dampingRatio: 0.55);

  /// Release spring for pressed feedback. Slightly lower damping so the scale
  /// visibly overshoots past 1.0 (≈1.006) before settling.
  static SpringSpec pressRelease() => spatial(stiffness: 520, dampingRatio: 0.5);

  /// Neighbour compression (squish) of adjacent buttons.
  static SpringSpec squish() => spatial(stiffness: 520, dampingRatio: 0.62);

  /// Spring used for programmatic scroll-to-bottom glides.
  static SpringSpec scrollGlide() =>
      spatial(stiffness: 300, dampingRatio: 0.92);
}
