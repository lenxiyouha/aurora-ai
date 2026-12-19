import 'package:flutter/services.dart';

/// Thin wrapper around iOS Taptic Engine feedback.
///
/// Every call is a no-op when [enabled] is false (user preference) or when the
/// platform has no haptics (web, desktop, simulator without Taptic).
abstract final class AuroraHaptics {
  static bool enabled = true;

  static void tap() {
    if (!enabled) return;
    HapticFeedback.selectionClick();
  }

  static void light() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
  }

  static void medium() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
  }

  static void success() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
  }
}
