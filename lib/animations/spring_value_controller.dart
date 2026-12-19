import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import 'expressive_springs.dart';

/// A [ValueListenable] whose value is driven by real spring physics.
///
/// Unlike `CurvedAnimation`, values are not clamped to `[0, 1]`, so spatial
/// springs are free to overshoot and settle. Retargeting preserves the current
/// velocity, which is what makes interrupting a spring mid-flight feel natural
/// (for example: scroll direction reversing, or the keyboard being dismissed
/// interactively).
///
/// The controller only notifies its own listeners; it never triggers a rebuild
/// of the widget tree above it.
class SpringValueController extends ChangeNotifier
    implements ValueListenable<double> {
  SpringValueController({
    required TickerProvider vsync,
    double initialValue = 0.0,
    this.spec = const SpringSpec(stiffness: 380, dampingRatio: 0.72),
  }) {
    _controller = AnimationController.unbounded(
      vsync: vsync,
      value: initialValue,
    )..addListener(_handleTick);
  }

  late final AnimationController _controller;

  /// Spring used when [animateTo] is called without an explicit override.
  SpringSpec spec;

  @override
  double get value => _controller.value;

  bool get isAnimating => _controller.isAnimating;

  /// Snaps to [target] without animation (used for initial states / resets).
  void jumpTo(double target) {
    _controller.stop();
    _controller.value = target;
  }

  /// Starts (or retargets) a spring towards [target].
  ///
  /// When a simulation is already running its instantaneous velocity is fed
  /// into the new simulation, so there is no visible kink in the curve.
  void animateTo(
    double target, {
    SpringSpec? spec,
    double? velocity,
    bool snapBelowTolerance = false,
  }) {
    final SpringSpec effectiveSpec = spec ?? this.spec;
    final double current = _controller.value;
    final double currentVelocity =
        velocity ?? (_controller.isAnimating ? _controller.velocity : 0.0);

    if ((current - target).abs() < 0.0001 && currentVelocity.abs() < 0.0001) {
      if (_controller.isAnimating) {
        _controller.stop();
      }
      return;
    }

    // Effects retargets can snap once they are within a hair of the target —
    // opacity and color are never allowed to bounce.
    if (snapBelowTolerance &&
        (current - target).abs() < 0.002 &&
        currentVelocity.abs() < 0.05) {
      _controller.stop();
      _controller.value = target;
      return;
    }

    _controller.animateWith(
      effectiveSpec.simulate(
        from: current,
        to: target,
        velocity: currentVelocity,
      ),
    );
  }

  void stop() => _controller.stop();

  void _handleTick() => notifyListeners();

  @override
  void dispose() {
    _controller.removeListener(_handleTick);
    _controller.dispose();
    super.dispose();
  }
}
