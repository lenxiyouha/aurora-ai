import 'dart:math' as math;

import 'package:m3_expressive/m3_expressive.dart' as m3x;
import 'package:m3_expressive/material_shapes.dart' as m3x_shapes;
import 'package:material_ui/material_ui.dart';

/// The streaming text cursor: a small M3 shape-morphing indicator that
/// continuously morphs between a circle and a gem while rotating gently.
///
/// Built on `m3_expressive`'s [M3ShapeMorphPainter] so the interpolation uses
/// real Material shape geometry rather than cross-fading two icons.
class StreamingCursor extends StatefulWidget {
  const StreamingCursor({super.key, this.size = 18, this.color});

  final double size;

  /// Defaults to `colorScheme.primary`.
  final Color? color;

  @override
  State<StreamingCursor> createState() => _StreamingCursorState();
}

class _StreamingCursorState extends State<StreamingCursor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color color = widget.color ?? Theme.of(context).colorScheme.primary;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, _) {
          final double t = _controller.value;
          // 0 → 1 → 0 with a smooth cosine, so the shape rests on the circle
          // at the loop boundary (no visible jump).
          final double morph = 0.5 - 0.5 * math.cos(t * math.pi * 2);
          return CustomPaint(
            size: Size.square(widget.size),
            painter: m3x.M3ShapeMorphPainter(
              shapeA: m3x_shapes.MaterialShapes.circle,
              shapeB: m3x_shapes.MaterialShapes.gem,
              morphProgress: Curves.easeInOutCubic.transform(morph),
              rotationAngle: math.sin(t * math.pi * 2) * 0.55,
              color: color,
            ),
          );
        },
      ),
    );
  }
}
