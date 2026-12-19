import 'package:aurora_ai/theme/expressive_theme.dart';
import 'package:aurora_ai/widgets/keyboard_reveal_container.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const Key _childKey = ValueKey<String>('reveal-child');

/// Reads the translation and scale applied by [KeyboardRevealContainer]'s two
/// [Transform] wrappers:
/// * the translate matrix has unit diagonal and a non-zero `ty`;
/// * the scale matrix has `sx == sy != 1`.
({double dy, double scale}) _readTransform(WidgetTester tester) {
  double dy = 0.0;
  double scale = 1.0;
  final Iterable<Transform> transforms = tester.widgetList<Transform>(
    find.ancestor(of: find.byKey(_childKey), matching: find.byType(Transform)),
  );
  for (final Transform transform in transforms) {
    final Matrix4 matrix = transform.transform;
    final double sx = matrix.entry(0, 0);
    if ((sx - 1.0).abs() > 0.0001) {
      scale = sx;
    } else {
      dy = matrix.entry(1, 3);
    }
  }
  return (dy: dy, scale: scale);
}

double _readOpacity(WidgetTester tester) {
  final Opacity opacity = tester.widget<Opacity>(
    find.ancestor(of: find.byKey(_childKey), matching: find.byType(Opacity)).first,
  );
  return opacity.opacity;
}

Future<void> _pumpHarness(
  WidgetTester tester, {

  required ValueNotifier<double> progress,
  required ValueNotifier<double> extent,
  required VoidCallback onChildBuild,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: ExpressiveTheme.light(),
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          padding: EdgeInsets.only(bottom: 34),
        ),
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: Align(
            alignment: Alignment.bottomCenter,
            child: KeyboardRevealContainer(
              keyboardProgress: progress,
              keyboardExtent: extent,
              child: Builder(
                builder: (BuildContext context) {
                  onChildBuild();
                  return const SizedBox(
                    key: _childKey,
                    width: 220,
                    height: 80,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The test engine can deliver asynchronous `fontsChange` system messages while
/// CJK fallback fonts are being resolved. Each attached paragraph schedules a
/// transient callback for the next frame; let real time pass and pump once so
/// none are left dangling when the test tears its tree down.
Future<void> _settleFontMessages(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 60)),
  );
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('composer rests above the safe area, then springs up on keyboard', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<double> progress = ValueNotifier<double>(0.0);
    final ValueNotifier<double> extent = ValueNotifier<double>(300.0);
    addTearDown(progress.dispose);
    addTearDown(extent.dispose);

    int childBuilds = 0;
    await _pumpHarness(
      tester,
      progress: progress,
      extent: extent,
      onChildBuild: () => childBuilds++,
    );
    expect(childBuilds, 1);

    // Resting: scale 0.92, opacity 0.92, bottom padding = gap 8 + inset 34.
    expect(_readTransform(tester).dy, 0.0);
    expect(_readTransform(tester).scale, closeTo(0.92, 0.0001));
    expect(_readOpacity(tester), closeTo(0.92, 0.0001));
    expect(
      tester.getBottomLeft(find.byKey(_childKey)).dy,
      closeTo(844 - 8 - 34, 0.01),
    );

    // Keyboard rises: the plugin drives progress 0 -> 1 frame by frame.
    progress.value = 1.0;

    double mostNegativeDy = 0.0;
    double peakScale = 0.0;
    double peakOpacity = 0.0;
    for (int frame = 0; frame < 160; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final ({double dy, double scale}) state = _readTransform(tester);
      if (state.dy < mostNegativeDy) mostNegativeDy = state.dy;
      if (state.scale > peakScale) peakScale = state.scale;
      final double opacity = _readOpacity(tester);
      if (opacity > peakOpacity) peakOpacity = opacity;
    }

    // Translation uses the spatial keyboard spring (k 420, ζ 0.68) and
    // overshoots past the 300px keyboard extent before settling.
    expect(mostNegativeDy, lessThan(-302));
    // Scale uses the same spatial spring, swelling past 1.0 (~1.004).
    expect(peakScale, greaterThan(1.002));
    // Opacity uses the effects spring (ζ 1.0) and never bounces past 1.0.
    expect(peakOpacity, lessThanOrEqualTo(1.0 + 1e-9));

    final ({double dy, double scale}) settled = _readTransform(tester);
    expect(settled.dy, closeTo(-300, 1.0));
    expect(settled.scale, closeTo(1.0, 0.003));
    expect(_readOpacity(tester), closeTo(1.0, 0.002));
    // Flush against the keyboard top edge: the cluster sits 300px higher with
    // only the 8px breathing gap left above the keyboard.
    expect(
      tester.getBottomLeft(find.byKey(_childKey)).dy,
      closeTo(844 - 8 - 300, 0.5),
    );

    // Keyboard hides again: returns to the resting layout.
    progress.value = 0.0;
    for (int frame = 0; frame < 160; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(_readTransform(tester).dy, closeTo(0.0, 0.5));
    expect(_readTransform(tester).scale, closeTo(0.92, 0.002));
    expect(_readOpacity(tester), closeTo(0.92, 0.002));
    expect(
      tester.getBottomLeft(find.byKey(_childKey)).dy,
      closeTo(844 - 8 - 34, 0.5),
    );

    // Per-frame keyboard updates must never rebuild the child subtree.
    expect(childBuilds, 1);

    await _settleFontMessages(tester);
  });

  testWidgets('follows incremental keyboard progress without jumping', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<double> progress = ValueNotifier<double>(0.0);
    final ValueNotifier<double> extent = ValueNotifier<double>(300.0);
    addTearDown(progress.dispose);
    addTearDown(extent.dispose);

    await _pumpHarness(
      tester,
      progress: progress,
      extent: extent,
      onChildBuild: () {},
    );

    // Mimic an iOS keyboard rising in small increments.
    double previousScale = _readTransform(tester).scale;
    for (int step = 1; step <= 10; step++) {
      progress.value = step / 10;
      await tester.pump(const Duration(milliseconds: 16));
      final ({double dy, double scale}) state = _readTransform(tester);
      // Continuous motion: the scale grows monotonically toward 1.0 without
      // ever snapping ahead of the spring.
      expect(state.scale, greaterThanOrEqualTo(previousScale - 0.001));
      expect(state.scale, lessThanOrEqualTo(1.02));
      expect(state.dy, lessThanOrEqualTo(0.0));
      previousScale = state.scale;
    }

    for (int frame = 0; frame < 140; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(_readTransform(tester).dy, closeTo(-300, 1.0));
    expect(_readOpacity(tester), closeTo(1.0, 0.002));

    await _settleFontMessages(tester);
  });
}
