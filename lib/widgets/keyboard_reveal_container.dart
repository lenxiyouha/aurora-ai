import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../animations/expressive_springs.dart';
import '../animations/spring_value_controller.dart';

/// The composer cluster's "surge from below" when the keyboard is summoned.
///
/// ## Inputs
/// * [child] — the bottom cluster (floating toolbar + composer).
/// * [keyboardProgress] — frame-by-frame keyboard progress `0 → 1`, driven by
///   `flutter_keyboard_controller`'s `CADisplayLink` tracker.
/// * [keyboardExtent] — full target keyboard height in logical pixels.
///
/// ## Motion model
/// Three independent spring followers convert progress into three channels:
///
/// | Channel | Spring | Default | Overshoot |
/// |---|---|---|---|
/// | Translation | spatial | `k = 420, ζ = 0.68` | yes |
/// | Scale `0.92 → 1.0` | spatial | `k = 420, ζ = 0.68` | yes (≈1.01) |
/// | Opacity `0.92 → 1.0` | effects | `k = 500, ζ = 1.0` | never |
///
/// The safe-area inset is read from `MediaQuery.paddingOf(context).bottom`
/// while the keyboard is hidden and folded into the bottom padding. As the
/// keyboard rises, that padding relaxes to zero with the effects spring while
/// the translation grows to the keyboard extent with the spatial spring, so
/// the cluster lands flush on the keyboard's top edge.
///
/// ## Rebuild isolation
/// Only this widget's [Transform]/[Opacity] wrappers rebuild per frame. The
/// [child] is passed through `AnimatedBuilder.child` and is never rebuilt by
/// keyboard ticks.
class KeyboardRevealContainer extends StatefulWidget {
  const KeyboardRevealContainer({
    super.key,
    required this.child,
    required this.keyboardProgress,
    required this.keyboardExtent,
    this.bottomGap = 8,
    this.restScale = 0.92,
    this.restOpacity = 0.92,
    this.spatialSpec,
    this.effectsSpec,
  });

  final Widget child;

  /// Keyboard progress in `[0, 1]`.
  final ValueListenable<double> keyboardProgress;

  /// Full keyboard height in logical pixels.
  final ValueListenable<double> keyboardExtent;

  /// Breathing room between the cluster and the keyboard top / home indicator.
  final double bottomGap;

  /// Scale when the keyboard is hidden (progress = 0).
  final double restScale;

  /// Opacity when the keyboard is hidden. Kept close to 1 so the resting
  /// composer remains crisp while still gaining presence as it rises.
  final double restOpacity;

  /// Defaults to [ExpressiveSprings.keyboardReveal] (`k = 420, ζ = 0.68`).
  final SpringSpec? spatialSpec;

  /// Defaults to [ExpressiveSprings.effects] (`k = 500, ζ = 1.0`).
  final SpringSpec? effectsSpec;

  @override
  State<KeyboardRevealContainer> createState() => _KeyboardRevealContainerState();
}

class _KeyboardRevealContainerState extends State<KeyboardRevealContainer>
    with TickerProviderStateMixin {
  late final SpringValueController _offset;
  late final SpringValueController _presence;
  late final SpringValueController _veil;
  late final Listenable _repaint;

  double _restingInset = 0.0;
  bool _restingInsetInitialized = false;

  SpringSpec get _spatial => widget.spatialSpec ?? ExpressiveSprings.keyboardReveal();
  SpringSpec get _effects => widget.effectsSpec ?? ExpressiveSprings.effects();

  @override
  void initState() {
    super.initState();
    _offset = SpringValueController(vsync: this, spec: _spatial);
    _presence = SpringValueController(vsync: this, spec: _spatial);
    _veil = SpringValueController(vsync: this, spec: _effects);
    _repaint = Listenable.merge(<Listenable>[_offset, _presence, _veil]);

    widget.keyboardProgress.addListener(_retarget);
    widget.keyboardExtent.addListener(_retarget);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Use MediaQuery.paddingOf only while the keyboard is hidden. Once it is
    // rising, the OS removes the bottom padding and this cached value keeps
    // the resting inset stable for the whole show/hide cycle.
    final double progress = widget.keyboardProgress.value;
    if (!_restingInsetInitialized || progress <= 0.0005) {
      final double inset = MediaQuery.paddingOf(context).bottom;
      _restingInset = inset.isFinite && inset > 0 ? inset : 0.0;
      _restingInsetInitialized = true;
    }
  }

  @override
  void didUpdateWidget(KeyboardRevealContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.keyboardProgress != widget.keyboardProgress) {
      oldWidget.keyboardProgress.removeListener(_retarget);
      widget.keyboardProgress.addListener(_retarget);
    }
    if (oldWidget.keyboardExtent != widget.keyboardExtent) {
      oldWidget.keyboardExtent.removeListener(_retarget);
      widget.keyboardExtent.addListener(_retarget);
    }
    if (oldWidget.spatialSpec != widget.spatialSpec ||
        oldWidget.effectsSpec != widget.effectsSpec) {
      _offset.spec = _spatial;
      _presence.spec = _spatial;
      _veil.spec = _effects;
    }
    _retarget();
  }

  void _retarget() {
    final double p = widget.keyboardProgress.value.clamp(0.0, 1.0);
    final double extent = widget.keyboardExtent.value;

    // Spatial channels may overshoot and settle.
    _offset.animateTo(p * extent, spec: _spatial);
    _presence.animateTo(p, spec: _spatial);

    // Effects channel is critically damped: no bounce on opacity or padding.
    _veil.animateTo(p, spec: _effects, snapBelowTolerance: true);
  }

  @override
  void dispose() {
    widget.keyboardProgress.removeListener(_retarget);
    widget.keyboardExtent.removeListener(_retarget);
    _offset.dispose();
    _presence.dispose();
    _veil.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _repaint,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        final double veil = _veil.value.clamp(0.0, 1.0);
        final double opacity = lerpDouble(
          widget.restOpacity,
          1.0,
          veil,
        )!.clamp(0.0, 1.0);
        // Presence deliberately is not clamped: the spatial spring overshoots
        // past 1.0, swelling the composer ~1% beyond full size before settling.
        final double scale = lerpDouble(widget.restScale, 1.0, _presence.value)!;
        final double bottomPadding =
            widget.bottomGap + _restingInset * (1.0 - veil);

        return Padding(
          padding: EdgeInsets.only(bottom: bottomPadding),
          child: Transform.translate(
            offset: Offset(0, -_offset.value),
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
