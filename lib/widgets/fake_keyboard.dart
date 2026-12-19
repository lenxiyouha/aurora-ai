import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../services/keyboard_preview_controller.dart';
import '../theme/expressive_shapes.dart';

/// A cosmetic iOS-style keyboard used only by the debug / preview mode.
///
/// It slides with the synthetic keyboard timeline (system easing), while the
/// composer above it responds with spring physics. It paints behind the
/// composer in the Stack so the composer's overshoot reads as surfacing from
/// beneath the keyboard's top edge.
class FakeKeyboard extends StatelessWidget {
  const FakeKeyboard({
    super.key,
    required this.progress,
    required this.totalExtent,
    required this.onDismiss,
  });

  final ValueListenable<double> progress;
  final double totalExtent;
  final VoidCallback onDismiss;

  static const List<String> _row1 = <String>['Q','W','E','R','T','Y','U','I','O','P'];
  static const List<String> _row2 = <String>['A','S','D','F','G','H','J','K','L'];
  static const List<String> _row3 = <String>['Z','X','C','V','B','N','M'];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();
    final double safeBottom =
        (totalExtent - KeyboardPreviewController.bodyHeight).clamp(0.0, 60.0);

    final Widget keyboard = Container(
      height: totalExtent,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: scheme.outlineVariant, width: 1),
        ),
      ),
      child: Column(
        children: <Widget>[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.keyboard_alt_outlined,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  '键盘动效预览',
                  style: texts.labelMedium!.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onDismiss,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(shapes.chipRadius + 8),
                    ),
                    child: Text(
                      '收起',
                      style: texts.labelMediumEmphasized!.copyWith(
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _KeyRow(keys: _row1),
          const SizedBox(height: 8),
          _KeyRow(keys: _row2, inset: 14),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: <Widget>[
                const _SpecialKey(icon: Icons.keyboard_arrow_up_rounded, flex: 3, filled: true),
                const SizedBox(width: 6),
                Expanded(
                  flex: 14,
                  child: Row(
                    children: <Widget>[
                      for (final String letter in _row3)
                        Expanded(child: _LetterKey(label: letter)),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const _SpecialKey(icon: Icons.backspace_outlined, flex: 3, filled: true),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: <Widget>[
                const _SpecialKey(label: '123', flex: 4, filled: true),
                const SizedBox(width: 6),
                const _SpecialKey(icon: Icons.emoji_emotions_outlined, flex: 3, filled: true),
                const SizedBox(width: 6),
                const _SpecialKey(label: '空格', flex: 10, filled: false),
                const SizedBox(width: 6),
                Expanded(
                  flex: 4,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(shapes.chipRadius),
                    ),
                    child: Text(
                      '完成',
                      style: texts.labelLargeEmphasized!.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 6 + safeBottom),
        ],
      ),
    );

    return IgnorePointer(
      ignoring: false,
      child: AnimatedBuilder(
        animation: progress,
        child: keyboard,
        builder: (BuildContext context, Widget? child) {
          final double p = progress.value.clamp(0.0, 1.0);
          return Transform.translate(
            offset: Offset(0, totalExtent * (1.0 - p)),
            child: child,
          );
        },
      ),
    );
  }
}

class _KeyRow extends StatelessWidget {
  const _KeyRow({required this.keys, this.inset = 0});

  final List<String> keys;
  final double inset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4 + inset),
      child: Row(
        children: <Widget>[
          for (final String key in keys)
            Expanded(child: _LetterKey(label: key)),
        ],
      ),
    );
  }
}

class _LetterKey extends StatelessWidget {
  const _LetterKey({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();

    return Container(
      height: 46,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(shapes.chipRadius),
      ),
      child: Text(
        label,
        style: theme.textTheme.titleMedium!.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SpecialKey extends StatelessWidget {
  const _SpecialKey({
    this.label,
    this.icon,
    required this.flex,
    required this.filled,
  });

  final String? label;
  final IconData? icon;
  final int flex;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();

    return Expanded(
      flex: flex,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? scheme.surfaceContainerHigh : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(shapes.chipRadius),
          border: filled ? Border.all(color: scheme.outlineVariant) : null,
        ),
        child: icon != null
            ? Icon(icon, size: 20, color: scheme.onSurfaceVariant)
            : Text(
                label ?? '',
                style: theme.textTheme.labelLarge!.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}
