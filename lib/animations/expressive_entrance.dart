import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import 'expressive_springs.dart';
import 'spring_value_controller.dart';

/// A one-shot entrance driven by a spatial spring.
///
/// The child starts at [beginOffset] / [beginScale] / [beginOpacity] and
/// springs to its natural position with a gentle overshoot. Only this widget
/// rebuilds per frame; [child] is passed through unchanged.
class ExpressiveEntrance extends StatefulWidget {
  const ExpressiveEntrance({
    super.key,
    required this.child,
    this.animate = true,
    this.beginOffset = const Offset(0, 28),
    this.beginScale = 0.94,
    this.beginOpacity = 0.0,
    this.alignment = Alignment.bottomCenter,
    this.spec,
    this.delay = Duration.zero,
  });

  final Widget child;

  /// When false the child is rendered directly in its final state.
  final bool animate;

  /// Translation offset at t = 0 (usually "from below").
  final Offset beginOffset;

  /// Scale at t = 0. Values above 1.0 at runtime are allowed (overshoot).
  final double beginScale;

  /// Opacity at t = 0. Opacity is clamped to `[0, 1]` at all times.
  final double beginOpacity;

  final Alignment alignment;

  /// Defaults to [ExpressiveSprings.spatial].
  final SpringSpec? spec;

  /// Optional stagger.
  final Duration delay;

  @override
  State<ExpressiveEntrance> createState() => _ExpressiveEntranceState();
}

class _ExpressiveEntranceState extends State<ExpressiveEntrance>
    with SingleTickerProviderStateMixin {
  late final SpringValueController _spring;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _spring = SpringValueController(
      vsync: this,
      initialValue: 0.0,
      spec: widget.spec ?? ExpressiveSprings.spatial(),
    );

    if (!widget.animate) {
      _spring.jumpTo(1.0);
    } else if (widget.delay == Duration.zero) {
      _start();
    } else {
      _delayTimer = Timer(widget.delay, _start);
    }
  }

  void _start() {
    if (!mounted) return;
    _spring.animateTo(1.0, spec: widget.spec ?? ExpressiveSprings.spatial());
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _spring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animate && widget.delay == Duration.zero) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _spring,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        final double t = _spring.value;
        final double opacity = lerpDouble(
          widget.beginOpacity,
          1.0,
          t,
        )!.clamp(0.0, 1.0);
        final double scale = lerpDouble(widget.beginScale, 1.0, t)!;

        Widget result = Transform.translate(
          offset: widget.beginOffset * (1.0 - t),
          child: Transform.scale(
            scale: scale,
            alignment: widget.alignment,
            child: child,
          ),
        );

        if (opacity < 0.999) {
          result = Opacity(opacity: opacity, child: result);
        }
        return result;
      },
    );
  }
}
