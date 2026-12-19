import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../animations/expressive_entrance.dart';
import '../animations/expressive_springs.dart';
import '../animations/spring_value_controller.dart';
import '../models/ai_mode.dart';
import 'expressive_pressable.dart';

/// A floating pill toolbar docked just above the composer.
///
/// * Springs into place from below on first appearance.
/// * Each mode chip morphs its shape (rounded square ⇄ pill) with a spatial
///   spring while its tonal fill fades with an effects spring (no bounce).
/// * Pressing a chip squeezes it with [ExpressivePressable].
class FloatingToolbar extends StatelessWidget {
  const FloatingToolbar({
    super.key,
    required this.modeNotifier,
    required this.onSelected,
    this.animateEntrance = true,
    this.delay = const Duration(milliseconds: 120),
  });

  final ValueListenable<AiMode> modeNotifier;
  final ValueChanged<AiMode> onSelected;
  final bool animateEntrance;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    final Widget bar = Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final AiMode mode in AiMode.values)
            _ModeChip(
              mode: mode,
              modeNotifier: modeNotifier,
              onTap: () => onSelected(mode),
            ),
        ],
      ),
    );

    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ExpressiveEntrance(
          animate: animateEntrance,
          beginOffset: const Offset(0, 22),
          beginScale: 0.88,
          beginOpacity: 0.0,
          alignment: Alignment.bottomCenter,
          spec: ExpressiveSprings.spatial(stiffness: 420, dampingRatio: 0.66),
          delay: delay,
          child: bar,
        ),
      ),
    );
  }
}

class _ModeChip extends StatefulWidget {
  const _ModeChip({
    required this.mode,
    required this.modeNotifier,
    required this.onTap,
  });

  final AiMode mode;
  final ValueListenable<AiMode> modeNotifier;
  final VoidCallback onTap;

  @override
  State<_ModeChip> createState() => _ModeChipState();
}

class _ModeChipState extends State<_ModeChip> with TickerProviderStateMixin {
  late final SpringValueController _tint;
  late final SpringValueController _shape;
  late bool _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.modeNotifier.value == widget.mode;
    _tint = SpringValueController(
      vsync: this,
      initialValue: _selected ? 1.0 : 0.0,
      spec: ExpressiveSprings.effects(),
    );
    _shape = SpringValueController(
      vsync: this,
      initialValue: _selected ? 1.0 : 0.0,
      spec: ExpressiveSprings.spatial(stiffness: 460, dampingRatio: 0.64),
    );
    widget.modeNotifier.addListener(_onModeChanged);
  }

  @override
  void didUpdateWidget(_ModeChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.modeNotifier != widget.modeNotifier) {
      oldWidget.modeNotifier.removeListener(_onModeChanged);
      widget.modeNotifier.addListener(_onModeChanged);
      _onModeChanged();
    }
  }

  void _onModeChanged() {
    final bool next = widget.modeNotifier.value == widget.mode;
    if (next == _selected) return;
    _selected = next;
    // Fill/ink changes use the critically damped effects spring.
    _tint.animateTo(
      next ? 1.0 : 0.0,
      spec: ExpressiveSprings.effects(),
      snapBelowTolerance: true,
    );
    // Shape and size changes use the under-damped spatial spring.
    _shape.animateTo(
      next ? 1.0 : 0.0,
      spec: ExpressiveSprings.spatial(stiffness: 460, dampingRatio: 0.64),
    );
  }

  @override
  void dispose() {
    widget.modeNotifier.removeListener(_onModeChanged);
    _tint.dispose();
    _shape.dispose();
    super.dispose();
  }

  IconData _iconFor(AiMode mode) {
    switch (mode) {
      case AiMode.spark:
        return Icons.auto_awesome_rounded;
      case AiMode.deep:
        return Icons.hub_rounded;
      case AiMode.quick:
        return Icons.bolt_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;

    return ExpressivePressable(
      onTap: widget.onTap,
      scaleOnPress: 0.93,
      semanticLabel: '${widget.mode.label}模式：${widget.mode.description}',
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[_tint, _shape]),
        builder: (BuildContext context, _) {
          final double tint = _tint.value.clamp(0.0, 1.0);
          final double shape = _shape.value.clamp(0.0, 1.0);
          final Color foreground = Color.lerp(
            scheme.onSurfaceVariant,
            scheme.onSecondaryContainer,
            tint,
          )!;
          final Color fill = Color.lerp(
            scheme.secondaryContainer.withValues(alpha: 0.0),
            scheme.secondaryContainer,
            tint,
          )!;
          final double radius = lerpDouble(14.0, 23.0, shape)!;

          return Container(
            height: 38,
            padding: EdgeInsets.symmetric(horizontal: lerpDouble(12, 15, shape)!),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(_iconFor(widget.mode), size: 17, color: foreground),
                const SizedBox(width: 6),
                Text(
                  widget.mode.label,
                  style: texts.labelLarge!.copyWith(
                    color: foreground,
                    fontWeight: _selected ? FontWeight.w800 : FontWeight.w600,
                    fontVariations: <FontVariation>[
                      FontVariation('wght', _selected ? 760 : 560),
                      const FontVariation('opsz', 14),
                      const FontVariation('GRAD', 12),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
