import 'package:material_ui/material_ui.dart';

import 'aurora_haptics.dart';
import 'sound_service.dart';

/// App-level preferences.
///
/// Kept deliberately small: theme mode and audio/haptic switches. It is only
/// updated from the settings sheet, so it never rebuilds the tree while the
/// keyboard or message animations are running.
class AppController extends ChangeNotifier {
  AppController({ThemeMode initialThemeMode = ThemeMode.system})
    : _themeMode = initialThemeMode;

  ThemeMode _themeMode;
  bool _soundEnabled = true;
  bool _hapticsEnabled = true;

  ThemeMode get themeMode => _themeMode;
  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;

  set themeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  /// Cycles system → light → dark.
  void cycleThemeMode() {
    themeMode = switch (_themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
  }

  set soundEnabled(bool value) {
    if (_soundEnabled == value) return;
    _soundEnabled = value;
    SoundService.instance.enabled = value;
    if (value) SoundService.instance.fire(SoundCue.toggle);
    notifyListeners();
  }

  set hapticsEnabled(bool value) {
    if (_hapticsEnabled == value) return;
    _hapticsEnabled = value;
    AuroraHaptics.enabled = value;
    if (value) AuroraHaptics.tap();
    notifyListeners();
  }
}

/// Exposes the [AppController] and palette capability to descendants.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required this.dynamicColorAvailable,
    required super.child,
  }) : super(notifier: controller);

  /// True when the OS supplied a wallpaper-derived palette (Android 12+).
  /// False on iOS, desktop, web and pre-Android 12 devices.
  final bool dynamicColorAvailable;

  static AppController of(BuildContext context) {
    final AppController? controller = maybeOf(context);
    assert(controller != null, 'No AppScope found above this context.');
    return controller!;
  }

  static AppController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier;
  }

  static AppScope? scopeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppScope>();
  }

  /// Reads the controller without registering a rebuild dependency. Use this
  /// inside callbacks such as button handlers.
  static AppController read(BuildContext context) {
    final AppController? controller =
        context.getInheritedWidgetOfExactType<AppScope>()?.notifier;
    assert(controller != null, 'No AppScope found above this context.');
    return controller!;
  }
}
