import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'expressive_springs.dart';
import 'spring_value_controller.dart';

/// Lifts its child (the message list) in sync with the keyboard, using a
/// calmer spring than the input cluster.
///
/// The input cluster uses `k = 420, ζ = 0.68`; this layer uses
/// `k = 380, ζ = 0.85`, so the composer surges ahead with a lively overshoot
/// while the list follows more steadily. The difference in phase is what
/// creates the layered, "rising from below" depth.
///
/// Only the [Transform] wrapper rebuilds per frame; [child] is never rebuilt.
class KeyboardLiftTransform extends StatefulWidget {
  const KeyboardLiftTransform({
    super.key,
    required this.progress,
    required this.extent,
    required this.child,
    this.spec,
  });

  /// Frame-by-frame keyboard progress in `[0, 1]`.
  final ValueListenable<double> progress;

  /// Full target keyboard height in logical pixels.
  final ValueListenable<double> extent;

  final Widget child;

  /// Defaults to [ExpressiveSprings.listFollow] (`k = 380, ζ = 0.85`).
  final SpringSpec? spec;

  @override
  State<KeyboardLiftTransform> createState() => _KeyboardLiftTransformState();
}

class _KeyboardLiftTransformState extends State<KeyboardLiftTransform>
    with SingleTickerProviderStateMixin {
  late final SpringValueController _lift;

  @override
  void initState() {
    super.initState();
    _lift = SpringValueController(
      vsync: this,
      spec: widget.spec ?? ExpressiveSprings.listFollow(),
    );
    widget.progress.addListener(_retarget);
    widget.extent.addListener(_retarget);
  }

  @override
  void didUpdateWidget(KeyboardLiftTransform oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      oldWidget.progress.removeListener(_retarget);
      widget.progress.addListener(_retarget);
    }
    if (oldWidget.extent != widget.extent) {
      oldWidget.extent.removeListener(_retarget);
      widget.extent.addListener(_retarget);
    }
    if (oldWidget.progress != widget.progress ||
        oldWidget.extent != widget.extent ||
        oldWidget.spec != widget.spec) {
      _retarget();
    }
  }

  void _retarget() {
    final double p = widget.progress.value.clamp(0.0, 1.0);
    final double target = p * widget.extent.value;
    _lift.animateTo(
      target,
      spec: widget.spec ?? ExpressiveSprings.listFollow(),
    );
  }

  @override
  void dispose() {
    widget.progress.removeListener(_retarget);
    widget.extent.removeListener(_retarget);
    _lift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _lift,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        return Transform.translate(
          offset: Offset(0, -_lift.value),
          child: child,
        );
      },
    );
  }
}
