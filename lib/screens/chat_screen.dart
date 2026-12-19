import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter/services.dart';
import 'package:flutter_keyboard_controller/flutter_keyboard_controller.dart';
import 'package:material_ui/material_ui.dart';

import '../animations/expressive_entrance.dart';
import '../animations/expressive_springs.dart';
import '../animations/keyboard_lift_transform.dart';
import '../animations/spring_value_controller.dart';
import '../models/ai_mode.dart';
import '../models/chat_message.dart';
import '../models/suggestion.dart';
import '../services/ai_service.dart';
import '../services/app_controller.dart';
import '../services/aurora_haptics.dart';
import '../services/chat_controller.dart';
import '../services/keyboard_preview_controller.dart';
import '../services/keyboard_reveal_bridge.dart';
import '../services/sound_service.dart';
import '../widgets/aurora_backdrop.dart';
import '../widgets/fake_keyboard.dart';
import '../widgets/flexible_top_app_bar.dart';
import '../widgets/floating_composer.dart';
import '../widgets/floating_toolbar.dart';
import '../widgets/keyboard_reveal_container.dart';
import '../widgets/measure_size.dart';
import '../widgets/message_list_view.dart';
import '../widgets/prompt_ideas_sheet.dart';
import '../widgets/rich_message_text.dart' show richMessageToPlainText;
import 'settings_sheet.dart';

/// Aurora's single-page conversation screen.
///
/// Layout is a [Stack] over a full-bleed tonal backdrop:
///
/// ```text
/// ┌──────────────────────────────────────────────┐
/// │ AuroraBackdrop (painted, never rebuilds)     │
/// │ ┌──────────────────────────────────────────┐ │
/// │ │ MessageListView                          │ │ ← KeyboardLiftTransform
/// │ │   (calmer spring: k 380, ζ 0.85)         │ │   follows the keyboard
/// │ └──────────────────────────────────────────┘ │
/// │ FlexibleTopAppBar (frozen glass, scroll-     │
/// │   driven spring collapse)                    │
/// │                         ┌──────────────────┐ │
/// │                         │ FloatingToolbar  │ │ ← KeyboardRevealContainer
/// │                         ├──────────────────┤ │   (surge spring: k 420,
/// │                         │ FloatingComposer │ │    ζ 0.68 + effects 1.0)
/// │                         └──────────────────┘ │
/// └──────────────────────────────────────────────┘
/// ```
///
/// `Scaffold.resizeToAvoidBottomInset` is `false`. The keyboard is tracked
/// frame by frame through [KeyboardRevealBridge] and `flutter_keyboard_controller`'s
/// `progressNotifier`; nothing here reads `MediaQuery.viewInsets` for layout.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.aiService});

  final AiService aiService;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  /// The synthetic keyboard preview is available in debug builds and in any
  /// build compiled with `--dart-define=AURORA_KEYBOARD_PREVIEW=true`.
  static const bool _previewSupported =
      kDebugMode || bool.fromEnvironment('AURORA_KEYBOARD_PREVIEW');

  static const double _expandedBarHeight = 102.0;
  static const SpringSpec _collapseSpec = SpringSpec(
    stiffness: 360,
    dampingRatio: 0.76,
  );

  late final ChatController _chat;
  late final TextEditingController _textController;
  late final FocusNode _composerFocus;
  late final ScrollController _scrollController;
  late final KeyboardRevealBridge _keyboardBridge;
  late final KeyboardPreviewController _preview;
  late final SpringValueController _topBarCollapse;
  final ValueNotifier<double> _clusterHeight = ValueNotifier<double>(118.0);

  bool _previewActive = false;
  double _lastCollapseTarget = 0.0;
  int _wordmarkPulse = 0;
  String? _toastText;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _chat = ChatController(aiService: widget.aiService, initialMode: AiMode.spark);
    _textController = TextEditingController();
    _composerFocus = FocusNode(debugLabel: 'AuroraComposer');
    _scrollController = ScrollController()
      ..addListener(_onScroll);
    _keyboardBridge = KeyboardRevealBridge()
      ..visible.addListener(_onKeyboardVisibilityChanged);
    _preview = KeyboardPreviewController(vsync: this);
    _topBarCollapse = SpringValueController(
      vsync: this,
      initialValue: 0.0,
      spec: _collapseSpec,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // `context.keyboard` (the subscribing getter) would rebuild this entire
    // screen on every CADisplayLink tick. `keyboardOrNull` looks up the same
    // KeyboardAnimation without registering an InheritedNotifier dependency;
    // the bridge then listens to its progressNotifier directly.
    final KeyboardAnimation? animation = context.keyboardOrNull;
    _keyboardBridge.attach(animation);
  }

  // ── Keyboard sound / haptic cues ─────────────────────────────────────────

  void _onKeyboardVisibilityChanged() {
    if (_previewActive) return;
    if (_keyboardBridge.visible.value) {
      SoundService.instance.fire(SoundCue.rise);
      AuroraHaptics.light();
    } else {
      SoundService.instance.fire(SoundCue.settle);
    }
  }

  // ── Flexible app bar collapse ────────────────────────────────────────────

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final double pixels = _scrollController.position.pixels;
    final double target = (pixels / 76.0).clamp(0.0, 1.0);
    if ((target - _lastCollapseTarget).abs() < 0.003) return;
    _lastCollapseTarget = target;
    _topBarCollapse.animateTo(target, spec: _collapseSpec);
  }

  // ── Actions ──────────────────────────────────────────────────────────────

  void _toggleSound() {
    final AppController app = AppScope.read(context);
    app.soundEnabled = !app.soundEnabled;
    AuroraHaptics.tap();
  }

  void _handleNewChat() {
    _chat.newChat();
    _textController.clear();
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    _lastCollapseTarget = 0.0;
    _topBarCollapse.animateTo(0.0, spec: _collapseSpec);
    SoundService.instance.fire(SoundCue.toggle);
    AuroraHaptics.tap();
    if (mounted) {
      setState(() => _wordmarkPulse++);
    }
  }

  void _handleSuggestion(SuggestionPrompt suggestion) {
    SoundService.instance.fire(SoundCue.send);
    AuroraHaptics.light();
    _chat.sendSuggestion(suggestion);
  }

  void _handleRegenerate(ChatMessage message) {
    SoundService.instance.fire(SoundCue.tap);
    AuroraHaptics.tap();
    _chat.regenerate(message.id);
  }

  void _handleToggleLike(ChatMessage message) {
    _chat.toggleLike(message.id);
    SoundService.instance.fire(SoundCue.tap);
  }

  Future<void> _handleCopy(ChatMessage message) async {
    await Clipboard.setData(
      ClipboardData(text: richMessageToPlainText(message.text)),
    );
    if (!mounted) return;
    SoundService.instance.fire(SoundCue.toggle);
    AuroraHaptics.tap();
    _showToast('回答已复制到剪贴板');
  }

  Future<void> _handlePlus() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final String? prompt = await showPromptIdeasSheet(context);
    if (!mounted || prompt == null) return;
    _textController.value = TextEditingValue(
      text: prompt,
      selection: TextSelection.collapsed(offset: prompt.length),
    );
    _composerFocus.requestFocus();
  }

  Future<void> _openSettings() async {
    final AppScope? scope = AppScope.scopeOf(context);
    FocusManager.instance.primaryFocus?.unfocus();
    final bool? previewResult = await showAuroraSettingsSheet(
      context,
      dynamicColorAvailable: scope?.dynamicColorAvailable ?? false,
      previewSupported: _previewSupported,
      previewActive: _previewActive,
    );
    if (!mounted || previewResult == null) return;
    if (previewResult) {
      _startPreview();
    } else {
      _stopPreview();
    }
  }

  // ── Synthetic keyboard preview ───────────────────────────────────────────

  void _startPreview() {
    if (!_previewSupported || _previewActive) return;
    final double bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    setState(() => _previewActive = true);
    SoundService.instance.fire(SoundCue.rise);
    AuroraHaptics.light();
    _preview.open(bottomInset: bottomInset);
  }

  void _stopPreview() {
    if (!_previewActive) return;
    SoundService.instance.fire(SoundCue.settle);
    AuroraHaptics.tap();
    timeDilation = 1.0;
    _preview.close().whenComplete(() {
      if (mounted) {
        setState(() => _previewActive = false);
      }
    });
  }

  // ── Toast ────────────────────────────────────────────────────────────────

  void _showToast(String text) {
    _toastTimer?.cancel();
    setState(() => _toastText = text);
    _toastTimer = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) {
        setState(() => _toastText = null);
      }
    });
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _composerFocus.dispose();
    _textController.dispose();
    _keyboardBridge.visible.removeListener(_onKeyboardVisibilityChanged);
    _keyboardBridge.dispose();
    _preview.dispose();
    _topBarCollapse.dispose();
    _clusterHeight.dispose();
    _chat.dispose();
    timeDilation = 1.0;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    // `viewPadding` is stable while the keyboard animates, unlike `padding`
    // or `viewInsets`. Using it here means ChatScreen itself never rebuilds
    // because of keyboard metrics.
    final EdgeInsets viewPadding = MediaQuery.viewPaddingOf(context);
    final double topContentPadding = viewPadding.top + _expandedBarHeight + 12;
    final double restingInset = viewPadding.bottom;

    // While previewing, every keyboard-aware widget listens to the synthetic
    // controller; otherwise it listens to the real CADisplayLink bridge.
    final ValueListenable<double> keyboardProgress =
        _previewActive ? _preview.progress : _keyboardBridge.progress;
    final ValueListenable<double> keyboardExtent =
        _previewActive ? _preview.extent : _keyboardBridge.extent;

    final SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
      statusBarColor: scheme.surface.withValues(alpha: 0.0),
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: scheme.surface.withValues(alpha: 0.0),
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarDividerColor: scheme.surface.withValues(alpha: 0.0),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        // Keyboard avoidance is fully custom: never let Scaffold resize the
        // body once, at the end of the system keyboard animation.
        resizeToAvoidBottomInset: false,
        backgroundColor: scheme.surface,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const AuroraBackdrop(),

            // 1. Conversation list, lifted with the calmer follow spring.
            Positioned.fill(
              child: KeyboardLiftTransform(
                progress: keyboardProgress,
                extent: keyboardExtent,
                child: MessageListView(
                  controller: _chat,
                  scrollController: _scrollController,
                  clusterHeight: _clusterHeight,
                  restingInset: restingInset,
                  topPadding: topContentPadding,
                  onSuggestion: _handleSuggestion,
                  onCopy: _handleCopy,
                  onRegenerate: _handleRegenerate,
                  onToggleLike: _handleToggleLike,
                ),
              ),
            ),

            // 2. Flexible app bar (overlays the list, frosted when collapsed).
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: FlexibleTopAppBar(
                collapse: _topBarCollapse,
                wordmarkPulse: _wordmarkPulse,
                onOpenSettings: _openSettings,
                onNewChat: _handleNewChat,
                onToggleSound: _toggleSound,
              ),
            ),

            // 3. Bottom cluster: floating mode toolbar + composer. It surges
            //    up from the bottom edge using the keyboard reveal springs.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: KeyboardRevealContainer(
                keyboardProgress: keyboardProgress,
                keyboardExtent: keyboardExtent,
                child: MeasureSize(
                  onChange: (Size size) {
                    if ((size.height - _clusterHeight.value).abs() > 0.5) {
                      _clusterHeight.value = size.height;
                    }
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      FloatingToolbar(
                        modeNotifier: _chat.modeNotifier,
                        onSelected: _chat.setMode,
                      ),
                      const SizedBox(height: 8),
                      FloatingComposer(
                        textController: _textController,
                        focusNode: _composerFocus,
                        generating: _chat.generatingNotifier,
                        readOnly: _previewActive,
                        onSend: _chat.send,
                        onStop: _chat.stop,
                        onPlus: _handlePlus,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 4. Lightweight toast (copy confirmation) — sits near the top so
            //    it is never hidden behind the keyboard.
            if (_toastText != null)
              Positioned(
                top: viewPadding.top + 66,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: ExpressiveEntrance(
                      key: ValueKey<String>(_toastText!),
                      beginOffset: const Offset(0, -18),
                      beginScale: 0.9,
                      beginOpacity: 0.0,
                      alignment: Alignment.topCenter,
                      spec: ExpressiveSprings.spatial(stiffness: 420, dampingRatio: 0.66),
                      child: _ToastPill(text: _toastText!),
                    ),
                  ),
                ),
              ),

            // 5. Synthetic keyboard for preview mode. Painted above the
            //    composer so the composer's overshoot reads as emerging from
            //    underneath the keyboard's top edge.
            if (_previewActive)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: FakeKeyboard(
                  progress: _preview.progress,
                  totalExtent: _preview.extent.value,
                  onDismiss: _stopPreview,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ToastPill extends StatelessWidget {
  const _ToastPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.check_circle_rounded,
            size: 16,
            color: scheme.inversePrimary,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: theme.textTheme.labelMediumEmphasized!.copyWith(
              color: scheme.onInverseSurface,
            ),
          ),
        ],
      ),
    );
  }
}
