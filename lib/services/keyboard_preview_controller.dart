import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// Small synthetic keyboard driver used by the debug / preview mode.
///
/// It mimics the *system* keyboard's own timeline (iOS eases the keyboard in
/// over ~0.25–0.4s). Aurora does not animate its UI with that curve — the
/// widgets turn this 0→1 progress into spring physics. The fake keyboard lets
/// reviewers experience the reveal on simulators, desktop and web where the
/// software keyboard may not appear.
class KeyboardPreviewController {
  KeyboardPreviewController({required TickerProvider vsync})
    : _controller = AnimationController(
        vsync: vsync,
        duration: const Duration(milliseconds: 380),
        reverseDuration: const Duration(milliseconds: 300),
      ) {
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _curve.addListener(() {
      if (!_disposed) {
        progress.value = _curve.value;
      }
    });
  }

  /// Height of the key area (excluding the bottom safe-area inset).
  static const double bodyHeight = 292;

  late final AnimationController _controller;
  late final CurvedAnimation _curve;

  final ValueNotifier<double> progress = ValueNotifier<double>(0.0);
  final ValueNotifier<double> extent = ValueNotifier<double>(0.0);
  bool _disposed = false;

  /// Slides the synthetic keyboard in. [bottomInset] is added to [extent] so
  /// the fake keyboard behaves like a real iOS keyboard frame that includes
  /// the home-indicator area.
  TickerFuture open({double bottomInset = 0}) {
    extent.value = bodyHeight + bottomInset;
    return _controller.forward(from: 0);
  }

  /// Slides the synthetic keyboard out. The caller removes the fake keyboard
  /// once this future completes.
  TickerFuture close() {
    return _controller.reverse();
  }

  void dispose() {
    _disposed = true;
    _curve.dispose();
    _controller.dispose();
    progress.dispose();
    extent.dispose();
  }
}
