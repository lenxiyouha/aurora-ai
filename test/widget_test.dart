import 'package:aurora_ai/main.dart';
import 'package:aurora_ai/screens/chat_screen.dart';
import 'package:aurora_ai/services/sound_service.dart';
import 'package:aurora_ai/widgets/aurora_backdrop.dart';
import 'package:aurora_ai/widgets/floating_composer.dart';
import 'package:aurora_ai/widgets/floating_toolbar.dart';
import 'package:aurora_ai/widgets/suggestion_deck.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
  setUp(() {
    // No audio plugin in the test harness; keep UI sound calls silent.
    SoundService.instance.enabled = false;

    // Stub the keyboard plugin's platform channels; the real implementation
    // ships in the iOS/Android app, not in flutter_tester.
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final String name in <String>[
      'flutter_keyboard_controller',
      'flutter_keyboard_controller/keyboard_events',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(name),
        (MethodCall call) async => null,
      );
    }
  });

  testWidgets('Aurora boots straight into the conversation screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AuroraBootstrap());
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.byType(AuroraBackdrop), findsOneWidget);
    expect(find.byType(FloatingToolbar), findsOneWidget);
    expect(find.byType(FloatingComposer), findsOneWidget);
    // The welcome state offers prompt ideas.
    expect(find.byType(SuggestionDeck), findsOneWidget);

    // The app bar exposes the top-level actions.
    expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
    expect(find.byIcon(Icons.edit_rounded), findsOneWidget);

    // The composer uses a filled text field with no underline indicator.
    final TextField field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.filled, isTrue);
    expect(field.maxLines, greaterThan(1));

    await _settleFontMessages(tester);
  });

  testWidgets('sending a message appends bubbles and switches to stop', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AuroraBootstrap());
    await tester.pump(const Duration(milliseconds: 600));

    await tester.enterText(find.byType(TextField), '测试一下');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('测试一下'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump(const Duration(milliseconds: 100));

    // The user bubble is on screen and the send button morphed to "stop".
    expect(find.text('测试一下'), findsWidgets);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);

    // Let the demo stream finish cleanly so no timers outlive the test.
    await tester.pump(const Duration(milliseconds: 900));
    for (int i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
    await _settleFontMessages(tester);
  });
}
