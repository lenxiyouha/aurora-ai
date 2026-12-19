import 'dart:async';

import 'package:flutter_keyboard_controller/flutter_keyboard_controller.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/chat_screen.dart';
import 'services/app_controller.dart';
import 'services/demo_ai_service.dart';
import 'services/sound_service.dart';
import 'theme/expressive_color_schemes.dart';
import 'theme/expressive_theme.dart';
import 'theme/expressive_typography.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Point google_fonts at the bundled Roboto Flex variable font and make sure
  // it never reaches for the network at runtime.
  ExpressiveTypography.configure();

  // Warm the low-latency players in the background; UI sounds degrade to a
  // silent no-op when audio is unavailable.
  unawaited(SoundService.instance.preload());

  runApp(const AuroraBootstrap());
}

/// Boots the app: resolves the tonal palette, creates the preference
/// controller and mounts [KeyboardProvider] **above** [MaterialApp].
///
/// `KeyboardProvider` has to sit above `MaterialApp` so every route (and the
/// `MediaQuery` it publishes) shares one keyboard animation clock. The reveal
/// widgets subscribe to its `KeyboardAnimation.progressNotifier` directly via
/// [KeyboardRevealBridge] instead of letting `Scaffold` jump by `viewInsets`.
class AuroraBootstrap extends StatefulWidget {
  const AuroraBootstrap({super.key});

  @override
  State<AuroraBootstrap> createState() => _AuroraBootstrapState();
}

class _AuroraBootstrapState extends State<AuroraBootstrap> {
  late final AppController _app;

  /// Starts from the brand seed so the very first frame is fully themed, then
  /// swaps to the wallpaper-derived palette when the platform provides one.
  ExpressivePalette _palette = ExpressiveColorSchemes.fallback();
  bool _dynamicColorAvailable = false;

  @override
  void initState() {
    super.initState();
    _app = AppController();
    unawaited(_resolveWallpaperPalette());
  }

  Future<void> _resolveWallpaperPalette() async {
    final ExpressivePalette? wallpaper =
        await ExpressiveColorSchemes.fromPlatformWallpaper();
    // iOS, desktop, web and pre-Android 12 devices return null: the brand
    // palette stays in place and the settings sheet reports it honestly.
    if (!mounted || wallpaper == null) return;
    setState(() {
      _palette = wallpaper;
      _dynamicColorAvailable = true;
    });
  }

  @override
  void dispose() {
    _app.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardProvider(
      // iOS: tapping outside or dragging dismisses interactively, matching the
      // system keyboard's own gesture handling.
      dismissBehavior: KeyboardDismissBehavior.onTapAndDrag,
      child: AppScope(
        controller: _app,
        dynamicColorAvailable: _dynamicColorAvailable,
        child: ListenableBuilder(
          listenable: _app,
          builder: (BuildContext context, Widget? _) {
            return MaterialApp(
              title: 'Aurora',
              debugShowCheckedModeBanner: false,
              theme: ExpressiveTheme.light(colorScheme: _palette.light),
              darkTheme: ExpressiveTheme.dark(colorScheme: _palette.dark),
              themeMode: _app.themeMode,
              // Theme swaps are pure color/tonal changes, so they use a calm
              // fade rather than a spatial spring.
              themeAnimationDuration: const Duration(milliseconds: 420),
              themeAnimationCurve: Curves.easeOutCubic,
              locale: const Locale('zh', 'CN'),
              supportedLocales: const <Locale>[
                Locale('zh', 'CN'),
                Locale('en'),
              ],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: ChatScreen(aiService: DemoAiService()),
            );
          },
        ),
      ),
    );
  }
}
