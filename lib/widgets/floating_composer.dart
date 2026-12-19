import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../animations/expressive_springs.dart';
import '../animations/spring_value_controller.dart';
import '../services/aurora_haptics.dart';
import '../services/sound_service.dart';
import '../theme/expressive_shapes.dart';
import 'expressive_pressable.dart';
import 'neighbor_squish.dart';

/// The floating composer: a filled, fully rounded TextField + neighbour-squish
/// actions, wrapped in a `surfaceContainerHighest` vessel with a thin outline.
///
/// Motion highlights:
/// * The vessel border tints toward `primary` with an effects spring on focus
///   (no bounce on color).
/// * The send button is a rounded square at rest and morphs into a circle
///   while pressed (spatial spring). When generating it becomes a stop button.
/// * Pressing either the "+" action or the send button compresses its
///   neighbour via [NeighborSquishController].
class FloatingComposer extends StatefulWidget {
  const FloatingComposer({
    super.key,
    required this.textController,
    required this.focusNode,
    required this.generating,
    required this.onSend,
    required this.onStop,
    required this.onPlus,
    this.readOnly = false,
  });

  final TextEditingController textController;
  final FocusNode focusNode;
  final ValueListenable<bool> generating;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;
  final VoidCallback onPlus;

  /// True while the synthetic keyboard preview is on screen: keeps the field
  /// from summoning the real system keyboard on top of the preview.
  final bool readOnly;

  @override
  State<FloatingComposer> createState() => _FloatingComposerState();
}

class _FloatingComposerState extends State<FloatingComposer>
    with SingleTickerProviderStateMixin {
  late final SpringValueController _focusTint;
  final NeighborSquishController _squish = NeighborSquishController();

  @override
  void initState() {
    super.initState();
    _focusTint = SpringValueController(
      vsync: this,
      initialValue: widget.focusNode.hasFocus ? 1.0 : 0.0,
      spec: ExpressiveSprings.effects(),
    );
    widget.focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(FloatingComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onFocusChanged);
      widget.focusNode.addListener(_onFocusChanged);
      _onFocusChanged();
    }
  }

  void _onFocusChanged() {
    _focusTint.animateTo(
      widget.focusNode.hasFocus ? 1.0 : 0.0,
      spec: ExpressiveSprings.effects(),
      snapBelowTolerance: true,
    );
  }

  void _submit() {
    if (widget.readOnly) return;
    final String text = widget.textController.text.trim();
    if (text.isEmpty || widget.generating.value) return;
    SoundService.instance.fire(SoundCue.send);
    AuroraHaptics.light();
    widget.onSend(text);
    widget.textController.clear();
    // Keep focus so the keyboard stays up and the user can continue typing.
    if (!widget.focusNode.hasFocus) {
      widget.focusNode.requestFocus();
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChanged);
    _focusTint.dispose();
    _squish.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: AnimatedBuilder(
        animation: _focusTint,
        builder: (BuildContext context, Widget? _) {
          final double focus = _focusTint.value.clamp(0.0, 1.0);
          final Color borderColor = Color.lerp(
            scheme.outline.withValues(alpha: 0.58),
            scheme.primary,
            focus,
          )!;
          return Container(
            // ignore: prefer_const_constructors
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(shapes.composerRadius),
              border: Border.all(color: borderColor, width: 1.1),
            ),
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                NeighborSquishItem(
                  controller: _squish,
                  index: 0,
                  child: ExpressivePressable(
                    enabled: !widget.readOnly,
                    onTap: widget.onPlus,
                    onPressChanged: (bool pressed) =>
                        _squish.setPressed(0, pressed),
                    semanticLabel: '来点灵感',
                    haptic: true,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: scheme.outlineVariant,
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 24,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextField(
                    controller: widget.textController,
                    focusNode: widget.focusNode,
                    readOnly: widget.readOnly,
                    minLines: 1,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    textCapitalization: TextCapitalization.sentences,
                    autocorrect: true,
                    enableSuggestions: true,
                    style: theme.textTheme.bodyLarge!.copyWith(
                      color: scheme.onSurface,
                      height: 1.45,
                      letterSpacing: 0.05,
                    ),
                    cursorColor: scheme.primary,
                    cursorWidth: 2.2,
                    cursorRadius: const Radius.circular(2),
                    decoration: InputDecoration(
                      hintText: '给 Aurora 发消息…',
                      hintStyle: theme.textTheme.bodyLarge!.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                        letterSpacing: 0.05,
                      ),
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest,
                      isDense: true,
                      contentPadding: const EdgeInsets.fromLTRB(6, 11, 6, 11),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: widget.textController,
                  builder: (BuildContext context, TextEditingValue value, _) {
                    return NeighborSquishItem(
                      controller: _squish,
                      index: 1,
                      child: _MorphingSendButton(
                        enabled: !widget.readOnly && value.text.trim().isNotEmpty,
                        generating: widget.generating,
                        onSend: _submit,
                        onStop: widget.onStop,
                        onPressChanged: (bool pressed) =>
                            _squish.setPressed(1, pressed),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// 46dp send button that morphs rounded-square → circle while pressed.
class _MorphingSendButton extends StatefulWidget {
  const _MorphingSendButton({
    required this.enabled,
    required this.generating,
    required this.onSend,
    required this.onStop,
    required this.onPressChanged,
  });

  final bool enabled;
  final ValueListenable<bool> generating;
  final VoidCallback onSend;
  final VoidCallback onStop;
  final ValueChanged<bool> onPressChanged;

  @override
  State<_MorphingSendButton> createState() => _MorphingSendButtonState();
}

class _MorphingSendButtonState extends State<_MorphingSendButton>
    with TickerProviderStateMixin {
  static const double _size = 46;
  static const double _squareRadius = 15;

  late final SpringValueController _morph;
  late final SpringValueController _armedTint;
  late final SpringValueController _stopTint;

  bool get _isGenerating => widget.generating.value;
  late bool _lastArmed;
  late bool _lastStop;

  @override
  void initState() {
    super.initState();
    _lastStop = _isGenerating;
    _lastArmed = widget.enabled && !_lastStop;
    _morph = SpringValueController(
      vsync: this,
      initialValue: 0.0,
      spec: ExpressiveSprings.spatial(stiffness: 520, dampingRatio: 0.58),
    );
    _armedTint = SpringValueController(
      vsync: this,
      initialValue: _lastArmed ? 1.0 : 0.0,
      spec: ExpressiveSprings.effects(),
    );
    _stopTint = SpringValueController(
      vsync: this,
      initialValue: _lastStop ? 1.0 : 0.0,
      spec: ExpressiveSprings.effects(),
    );
    widget.generating.addListener(_syncTargets);
  }

  @override
  void didUpdateWidget(_MorphingSendButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.generating != widget.generating) {
      oldWidget.generating.removeListener(_syncTargets);
      widget.generating.addListener(_syncTargets);
    }
    _syncTargets();
  }

  /// Retargets the critically damped fills only when the logical state flips.
  /// Calling this on every keystroke would otherwise re-seed the spring with
  /// the same target and unnecessarily prolong its settling tail.
  void _syncTargets() {
    final bool stop = _isGenerating;
    final bool armed = widget.enabled && !stop;
    if (armed != _lastArmed) {
      _lastArmed = armed;
      _armedTint.animateTo(
        armed ? 1.0 : 0.0,
        spec: ExpressiveSprings.effects(),
        snapBelowTolerance: true,
      );
    }
    if (stop != _lastStop) {
      _lastStop = stop;
      _stopTint.animateTo(
        stop ? 1.0 : 0.0,
        spec: ExpressiveSprings.effects(),
        snapBelowTolerance: true,
      );
    }
  }

  void _handlePressChanged(bool pressed) {
    // Shape morph: rounded square (radius 15) → circle (radius 23) → back,
    // driven by an under-damped spatial spring.
    _morph.animateTo(
      pressed ? 1.0 : 0.0,
      spec: pressed
          ? ExpressiveSprings.spatial(stiffness: 560, dampingRatio: 0.56)
          : ExpressiveSprings.pressRelease(),
    );
    widget.onPressChanged(pressed);
  }

  void _handleTap() {
    if (_isGenerating) {
      widget.onStop();
    } else if (widget.enabled) {
      widget.onSend();
    }
  }

  @override
  void dispose() {
    widget.generating.removeListener(_syncTargets);
    _morph.dispose();
    _armedTint.dispose();
    _stopTint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[_morph, _armedTint, _stopTint]),
      builder: (BuildContext context, _) {
        final double morph = _morph.value.clamp(0.0, 1.0);
        final double armed = _armedTint.value.clamp(0.0, 1.0);
        final double stop = _stopTint.value.clamp(0.0, 1.0);

        Color background = Color.lerp(
          scheme.surfaceContainerHigh,
          scheme.primary,
          armed,
        )!;
        background = Color.lerp(background, scheme.inverseSurface, stop)!;

        Color foreground = Color.lerp(
          scheme.onSurfaceVariant.withValues(alpha: 0.55),
          scheme.onPrimary,
          armed,
        )!;
        foreground = Color.lerp(foreground, scheme.onInverseSurface, stop)!;

        final double radius = lerpDouble(
          _squareRadius,
          _size / 2,
          morph,
        )!;
        final bool interactive = _isGenerating || widget.enabled;

        return ExpressivePressable(
          enabled: interactive,
          onTap: _handleTap,
          onPressChanged: _handlePressChanged,
          scaleOnPress: 0.94,
          haptic: false,
          semanticLabel: _isGenerating ? '停止生成' : '发送消息',
          child: Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(radius),
            ),
            alignment: Alignment.center,
            child: Icon(
              _isGenerating ? Icons.stop_rounded : Icons.arrow_upward_rounded,
              size: 23,
              color: foreground,
            ),
          ),
        );
      },
    );
  }
}
