import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Ambient tonal background for the chat.
///
/// Material 3 Expressive builds depth from tonal color rather than shadows, so
/// the backdrop is a composition of low-chroma `*Container` roles drifting
/// slowly behind the conversation. The [CustomPainter] repaints directly from
/// the [AnimationController] (`repaint:`), so the widget tree never rebuilds
/// per frame.
class AuroraBackdrop extends StatefulWidget {
  const AuroraBackdrop({super.key});

  @override
  State<AuroraBackdrop> createState() => _AuroraBackdropState();
}

class _AuroraBackdropState extends State<AuroraBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift;

  @override
  void initState() {
    super.initState();
    _drift = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ColoredBox(color: scheme.surface),
          CustomPaint(
            painter: _AuroraBackdropPainter(
              animation: _drift,
              scheme: scheme,
            ),
          ),
        ],
      ),
    );
  }
}

class _AuroraBackdropPainter extends CustomPainter {
  _AuroraBackdropPainter({required this.animation, required this.scheme})
    : super(repaint: animation);

  final Animation<double> animation;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double phase = animation.value * math.pi * 2;
    final bool dark = scheme.brightness == Brightness.dark;
    final double strength = dark ? 0.62 : 1.0;

    void blob({
      required Offset center,
      required double radius,
      required Color color,
      required double alpha,
    }) {
      final Rect rect = Rect.fromCircle(center: center, radius: radius);
      final Paint paint = Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            color.withValues(alpha: (alpha * strength).clamp(0.0, 1.0)),
            color.withValues(alpha: 0.0),
          ],
          stops: const <double>[0.0, 1.0],
        ).createShader(rect);
      canvas.drawCircle(center, radius, paint);
    }

    // Top-right: the primary aurora bloom behind the title.
    blob(
      center: Offset(
        w * (0.96 + 0.035 * math.sin(phase)),
        h * (0.07 + 0.02 * math.cos(phase * 0.8)),
      ),
      radius: w * 0.86,
      color: scheme.primaryContainer,
      alpha: dark ? 0.62 : 0.92,
    );

    // Left-middle: a cooler counterweight.
    blob(
      center: Offset(
        w * (-0.10 + 0.03 * math.cos(phase * 0.7)),
        h * (0.37 + 0.03 * math.sin(phase + 0.8)),
      ),
      radius: w * 0.68,
      color: scheme.tertiaryContainer,
      alpha: dark ? 0.38 : 0.62,
    );

    // Lower-right: warm lift behind the composer.
    blob(
      center: Offset(
        w * (1.02 + 0.03 * math.sin(phase + 1.9)),
        h * (0.88 + 0.02 * math.cos(phase * 0.9)),
      ),
      radius: w * 0.78,
      color: scheme.secondaryContainer,
      alpha: dark ? 0.36 : 0.6,
    );

    // Expressive geometric accents: thin orbit rings and a few satellite dots.
    final Paint orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..color = scheme.primary.withValues(alpha: dark ? 0.22 : 0.16);
    final Offset orbitCenter = Offset(w * 0.9, h * 0.12);
    canvas.drawCircle(orbitCenter, w * 0.5, orbit);
    canvas.drawCircle(orbitCenter, w * 0.72, orbit..color = scheme.outlineVariant.withValues(alpha: dark ? 0.16 : 0.34));

    final Paint dot = Paint()..color = scheme.tertiary.withValues(alpha: dark ? 0.55 : 0.55);
    final double a1 = -2.35 + 0.12 * math.sin(phase);
    canvas.drawCircle(
      orbitCenter + Offset(math.cos(a1), math.sin(a1)) * (w * 0.5),
      4.5,
      dot,
    );
    final Paint dot2 = Paint()..color = scheme.primary.withValues(alpha: dark ? 0.6 : 0.55);
    final double a2 = 1.15 + 0.1 * math.cos(phase * 0.8);
    canvas.drawCircle(
      orbitCenter + Offset(math.cos(a2), math.sin(a2)) * (w * 0.72),
      3.0,
      dot2,
    );

    // Quiet dotted texture near the lower-left for tactile depth.
    final Paint grain = Paint()..color = scheme.outline.withValues(alpha: dark ? 0.16 : 0.14);
    for (int row = 0; row < 4; row++) {
      for (int col = 0; col < 5; col++) {
        canvas.drawCircle(
          Offset(w * 0.07 + col * 14.0, h * 0.78 + row * 14.0),
          1.5,
          grain,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_AuroraBackdropPainter oldDelegate) =>
      oldDelegate.scheme != scheme;
}
