import 'package:material_ui/material_ui.dart';

import '../animations/expressive_springs.dart';
import '../animations/spring_value_controller.dart';
import '../services/aurora_haptics.dart';
import '../services/sound_service.dart';

/// A pressable region with spring scale feedback (1.0 → 0.96 → 1.0).
///
/// * Press-down uses a stiff spatial spring for an immediate response.
/// * Release uses a lower-damping spring, so the scale overshoots slightly
///   past 1.0 before resting — never an easing curve.
/// * No ripple / splash: Material 3 Expressive relies on motion and tonal
///   state layers instead of InkWell ripples.
class ExpressivePressable extends StatefulWidget {
  const ExpressivePressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.scaleOnPress = 0.96,
    this.semanticLabel,
    this.onPressChanged,
    this.haptic = true,
    this.sound,
    this.cursor = SystemMouseCursors.click,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enabled;
  final double scaleOnPress;
  final String? semanticLabel;

  /// Lets a parent (e.g. neighbour squish) know when this button is held.
  final ValueChanged<bool>? onPressChanged;
  final bool haptic;

  /// Optional sound cue fired on a successful tap.
  final SoundCue? sound;

  final MouseCursor cursor;

  @override
  State<ExpressivePressable> createState() => _ExpressivePressableState();
}

class _ExpressivePressableState extends State<ExpressivePressable>
    with SingleTickerProviderStateMixin {
  late final SpringValueController _scale;

  @override
  void initState() {
    super.initState();
    _scale = SpringValueController(
      vsync: this,
      initialValue: 1.0,
      spec: ExpressiveSprings.spatial(),
    );
  }

  void _handleDown(TapDownDetails _) {
    if (!widget.enabled) return;
    _scale.animateTo(widget.scaleOnPress, spec: ExpressiveSprings.press());
    widget.onPressChanged?.call(true);
    if (widget.haptic) AuroraHaptics.tap();
  }

  void _handleRelease() {
    if (!widget.enabled) return;
    _scale.animateTo(1.0, spec: ExpressiveSprings.pressRelease());
    widget.onPressChanged?.call(false);
  }

  void _handleTap() {
    if (!widget.enabled) return;
    widget.onTap?.call();
    final SoundCue? cue = widget.sound;
    if (cue != null) SoundService.instance.fire(cue);
  }

  void _handleLongPress() {
    widget.onLongPress?.call();
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool interactive =
        widget.enabled && (widget.onTap != null || widget.onLongPress != null);

    Widget child = AnimatedBuilder(
      animation: _scale,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        return Transform.scale(scale: _scale.value, child: child);
      },
    );

    child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null ? _handleDown : null,
      onTapUp: widget.onTap != null ? (_) => _handleRelease() : null,
      onTapCancel: widget.onTap != null ? _handleRelease : null,
      onTap: widget.onTap != null ? _handleTap : null,
      onLongPress: widget.onLongPress != null ? _handleLongPress : null,
      child: child,
    );

    if (widget.cursor != MouseCursor.defer) {
      child = MouseRegion(
        cursor: widget.enabled ? widget.cursor : SystemMouseCursors.basic,
        child: child,
      );
    }

    return Semantics(
      button: interactive,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      child: child,
    );
  }
}
