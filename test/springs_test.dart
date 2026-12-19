import 'package:aurora_ai/animations/expressive_springs.dart';
import 'package:aurora_ai/animations/spring_value_controller.dart';
import 'package:aurora_ai/services/keyboard_preview_controller.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';

/// Samples a simulated spring and returns the extreme value it reaches and
/// the time it takes to settle.
({double peak, double settleSeconds}) _sample(
  SpringSpec spec, {
  double from = 0.0,
  double to = 1.0,
}) {
  final SpringSimulation simulation = spec.simulate(from: from, to: to);
  double peak = from;
  double t = 0.0;
  const double dt = 1 / 120;
  while (!simulation.isDone(t) && t < 5.0) {
    final double x = simulation.x(t);
    if ((x - from).abs() > (peak - from).abs()) peak = x;
    t += dt;
  }
  return (peak: peak, settleSeconds: t);
}

void main() {
  test('spring tokens match the Material 3 Expressive phone defaults', () {
    final SpringSpec spatial = ExpressiveSprings.spatial();
    expect(spatial.stiffness, 380);
    expect(spatial.dampingRatio, 0.72);

    final SpringSpec effects = ExpressiveSprings.effects();
    expect(effects.stiffness, 500);
    expect(effects.dampingRatio, 1.0);

    final SpringSpec keyboard = ExpressiveSprings.keyboardReveal();
    expect(keyboard.stiffness, 420);
    expect(keyboard.dampingRatio, 0.68);

    final SpringSpec list = ExpressiveSprings.listFollow();
    expect(list.stiffness, 380);
    expect(list.dampingRatio, 0.85);

    // Damping coefficient is derived from the ratio, not passed through raw.
    expect(
      spatial.dampingCoefficient,
      closeTo(2 * 0.72 * spatial.naturalFrequency, 0.0001),
    );
    expect(
      effects.dampingCoefficient,
      closeTo(2 * effects.naturalFrequency, 0.0001),
    );
  });

  test('spatial springs visibly overshoot while effects springs never do', () {
    final ({double peak, double settleSeconds}) spatial = _sample(
      ExpressiveSprings.spatial(),
    );
    expect(spatial.peak, greaterThan(1.01), reason: 'spatial should overshoot');
    expect(spatial.peak, lessThan(1.10));
    expect(spatial.settleSeconds, lessThan(2.0));

    final ({double peak, double settleSeconds}) keyboard = _sample(
      ExpressiveSprings.keyboardReveal(),
    );
    expect(keyboard.peak, greaterThan(1.03));
    expect(keyboard.peak, lessThan(1.15));

    final ({double peak, double settleSeconds}) effects = _sample(
      ExpressiveSprings.effects(),
    );
    expect(effects.peak, lessThanOrEqualTo(1.0000001));

    // Lower damping on the composer than the list gives the two layers a
    // readable hierarchy: the composer surges, the list follows.
    final double composerPeak = _sample(
      ExpressiveSprings.keyboardReveal(),
      to: 300,
    ).peak;
    final double listPeak = _sample(
      ExpressiveSprings.listFollow(),
      to: 300,
    ).peak;
    expect(composerPeak, greaterThan(listPeak));
  });

  testWidgets('SpringValueController overshoots, settles and keeps velocity on retarget', (
    WidgetTester tester,
  ) async {
    final SpringValueController controller = SpringValueController(
      vsync: const TestVSync(),
      spec: ExpressiveSprings.spatial(),
    );
    addTearDown(controller.dispose);

    controller.animateTo(1.0);
    double peak = 0.0;
    for (int i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (controller.value > peak) peak = controller.value;
    }
    expect(peak, greaterThan(1.01));
    expect(controller.value, closeTo(1.0, 0.002));
    expect(controller.isAnimating, isFalse);

    // Retargeting mid-flight must not jump: the value is continuous.
    controller.jumpTo(0.0);
    controller.animateTo(1.0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final double before = controller.value;
    expect(before, greaterThan(0.0));
    expect(before, lessThan(1.0));
    controller.animateTo(0.0);
    await tester.pump(const Duration(milliseconds: 16));
    expect((controller.value - before).abs(), lessThan(0.2));
  });

  testWidgets('effects springs can snap below tolerance without bouncing', (
    WidgetTester tester,
  ) async {
    final SpringValueController controller = SpringValueController(
      vsync: const TestVSync(),
      initialValue: 0.9985,
      spec: ExpressiveSprings.effects(),
    );
    addTearDown(controller.dispose);

    controller.animateTo(1.0, snapBelowTolerance: true);
    expect(controller.value, 1.0);
    expect(controller.isAnimating, isFalse);
  });

  testWidgets('KeyboardPreviewController mimics the system keyboard timeline', (
    WidgetTester tester,
  ) async {
    final KeyboardPreviewController preview = KeyboardPreviewController(vsync: tester);
    addTearDown(preview.dispose);

    expect(KeyboardPreviewController.bodyHeight, 292);
    preview.open(bottomInset: 34);
    expect(preview.extent.value, 326);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(preview.progress.value, greaterThan(0.0));
    expect(preview.progress.value, lessThan(1.0));

    await tester.pump(const Duration(milliseconds: 400));
    expect(preview.progress.value, 1.0);

    preview.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(preview.progress.value, lessThan(1.0));
    expect(preview.progress.value, greaterThan(0.0));

    await tester.pump(const Duration(milliseconds: 400));
    expect(preview.progress.value, 0.0);
  });
}
