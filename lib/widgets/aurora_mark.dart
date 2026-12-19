import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Aurora's brand mark: an expressive four-point spark sitting in a tonal
/// squircle. All colors are derived from the active [ColorScheme].
class AuroraMark extends StatelessWidget {
  const AuroraMark({super.key, this.size = 44, this.glow = true});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color end = Color.lerp(scheme.primary, scheme.tertiary, 0.72)!;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.34),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[scheme.primary, end],
        ),
        boxShadow: glow
            ? <BoxShadow>[
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.22),
                  blurRadius: size * 0.5,
                  spreadRadius: -size * 0.08,
                  offset: Offset(0, size * 0.16),
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        painter: _SparkPainter(
          color: scheme.onPrimary,
          accent: scheme.onPrimary.withValues(alpha: 0.55),
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  const _SparkPainter({required this.color, required this.accent});

  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    final Offset c = Offset(size.width * 0.48, size.height * 0.52);

    // Main four-point spark with concave quadratic sides.
    Path spark(Offset center, double r, {double pinch = 0.14}) {
      final double top = center.dy - r;
      final double bottom = center.dy + r;
      final double left = center.dx - r;
      final double right = center.dx + r;
      final double k = r * pinch;
      return Path()
        ..moveTo(center.dx, top)
        ..quadraticBezierTo(center.dx + k, center.dy - k, right, center.dy)
        ..quadraticBezierTo(center.dx + k, center.dy + k, center.dx, bottom)
        ..quadraticBezierTo(center.dx - k, center.dy + k, left, center.dy)
        ..quadraticBezierTo(center.dx - k, center.dy - k, center.dx, top)
        ..close();
    }

    canvas.drawPath(spark(c, s * 0.31), Paint()..color = color);

    // A smaller satellite spark keeps the mark asymmetric and lively.
    final Offset small = Offset(size.width * 0.76, size.height * 0.25);
    canvas.drawPath(
      spark(small, s * 0.095, pinch: 0.12),
      Paint()..color = accent,
    );

    // Orbit ring fragment.
    final Paint ring = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, s * 0.035)
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: s * 0.39),
      -math.pi * 0.94,
      math.pi * 0.42,
      false,
      ring,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.accent != accent;
}
