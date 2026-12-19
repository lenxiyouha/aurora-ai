import 'package:flutter/foundation.dart';
import 'package:flutter_keyboard_controller/flutter_keyboard_controller.dart';

/// Adapts the plugin's [KeyboardAnimation] into two minimal notifiers that the
/// reveal widgets consume:
///
/// * [progress] — frame-by-frame keyboard progress in `[0, 1]`.
/// * [extent] — the full target keyboard height (logical pixels), cached for
///   the duration of the show/hide cycle so the closing animation still knows
///   how far it is travelling.
///
/// Why not read `context.keyboard` directly in the screen? That getter
/// subscribes the calling widget to the [InheritedNotifier], so the *whole
/// screen* would rebuild on every CADisplayLink tick. Instead the screen calls
/// [attach] once with `context.keyboardOrNull`, and only the leaf widgets that
/// listen to these notifiers animate.
class KeyboardRevealBridge {
  KeyboardRevealBridge();

  /// 0 = fully hidden, 1 = fully shown.
  final ValueNotifier<double> progress = ValueNotifier<double>(0.0);

  /// Target keyboard height in logical pixels (never decreases mid-hide).
  final ValueNotifier<double> extent = ValueNotifier<double>(0.0);

  /// Whether the keyboard is currently visible or animating.
  final ValueNotifier<bool> visible = ValueNotifier<bool>(false);

  KeyboardAnimation? _animation;
  bool _disposed = false;

  bool get isAttached => _animation != null;

  /// Starts mirroring the plugin's notifiers. Pass `context.keyboardOrNull`.
  void attach(KeyboardAnimation? animation) {
    if (identical(_animation, animation)) return;
    _detach();
    _animation = animation;
    if (animation == null || _disposed) return;
    animation.progressNotifier.addListener(_onProgress);
    animation.lastEventNotifier.addListener(_onEvent);
    _onEvent();
    _onProgress();
  }

  void _detach() {
    final KeyboardAnimation? animation = _animation;
    if (animation == null) return;
    animation.progressNotifier.removeListener(_onProgress);
    animation.lastEventNotifier.removeListener(_onEvent);
    _animation = null;
  }

  void _onProgress() {
    final KeyboardAnimation? animation = _animation;
    if (animation == null || _disposed) return;

    final double p = animation.progress.clamp(0.0, 1.0);
    final double h = animation.height;

    // Fallback when the initial willShow/didShow event was missed: the plugin
    // reports progress as currentHeight / max(startHeight, endHeight), so
    // height / progress recovers the full target extent.
    if (p > 0.08) {
      final double implied = h / p;
      if (implied > 24 && (extent.value - implied).abs() > 1.0) {
        extent.value = implied;
      }
    }

    if ((progress.value - p).abs() > 0.0005) {
      progress.value = p;
    }
    final bool nowVisible = p > 0.0005;
    if (visible.value != nowVisible) {
      visible.value = nowVisible;
    }
  }

  void _onEvent() {
    final KeyboardEventData? event = _animation?.lastEvent;
    if (event == null || _disposed) return;
    switch (event.type) {
      case KeyboardEventType.willShow:
      case KeyboardEventType.didShow:
        if (event.height > 0) {
          extent.value = event.height;
        }
      case KeyboardEventType.move:
      case KeyboardEventType.interactive:
      case KeyboardEventType.willHide:
      case KeyboardEventType.didHide:
        // Keep the cached extent: the hide animation still travels across it.
        break;
    }
  }

  void dispose() {
    _disposed = true;
    _detach();
    progress.dispose();
    extent.dispose();
    visible.dispose();
  }
}
