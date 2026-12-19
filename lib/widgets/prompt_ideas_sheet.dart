import 'package:material_ui/material_ui.dart';

import '../services/sound_service.dart';
import '../theme/expressive_shapes.dart';
import 'expressive_pressable.dart';

/// Bottom sheet with a few unexpected starting points for the composer's "+".
///
/// Returns the chosen prompt, or `null` when dismissed.
Future<String?> showPromptIdeasSheet(BuildContext context) {
  final ColorScheme scheme = Theme.of(context).colorScheme;
  final ExpressiveShapeTheme shapes =
      Theme.of(context).extension<ExpressiveShapeTheme>() ??
      const ExpressiveShapeTheme();

  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    elevation: 0,
    backgroundColor: scheme.surfaceContainerLow,
    barrierColor: scheme.scrim.withValues(alpha: 0.42),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(shapes.sheetRadius),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (BuildContext context) => const _PromptIdeasSheet(),
  );
}

class _PromptIdeasSheet extends StatelessWidget {
  const _PromptIdeasSheet();

  static const List<(IconData, String, String)> _ideas = <(IconData, String, String)>[
    (
      Icons.edit_note_rounded,
      '三行小记',
      '把今天发生的一件小事，写成三行有画面感的文字',
    ),
    (
      Icons.lightbulb_outline_rounded,
      '费曼一下',
      '用费曼学习法，向 12 岁的我解释什么是复利',
    ),
    (
      Icons.timer_outlined,
      '专注冲刺',
      '帮我设计一个 25 分钟内能完成的专注工作计划',
    ),
    (
      Icons.explore_outlined,
      '城市漫游',
      '给我三个不容易撞款的城市漫游点子',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(shapes.medium),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 21,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '不知道问什么？',
                      style: texts.titleLargeEmphasized!.copyWith(
                        color: scheme.onSurface,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '挑一个起点，Aurora 会顺着你的话继续。',
                      style: texts.bodyMedium!.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < _ideas.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _IdeaCard(
                icon: _ideas[i].$1,
                title: _ideas[i].$2,
                prompt: _ideas[i].$3,
                index: i,
              ),
            ),
        ],
      ),
    );
  }
}

class _IdeaCard extends StatelessWidget {
  const _IdeaCard({
    required this.icon,
    required this.title,
    required this.prompt,
    required this.index,
  });

  final IconData icon;
  final String title;
  final String prompt;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;

    final (Color container, Color onContainer) = switch (index % 4) {
      0 => (scheme.primaryContainer, scheme.onPrimaryContainer),
      1 => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      2 => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      _ => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    };

    return ExpressivePressable(
      onTap: () {
        SoundService.instance.fire(SoundCue.toggle);
        Navigator.of(context).pop(prompt);
      },
      haptic: false,
      semanticLabel: '$title：$prompt',
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: container,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 20, color: onContainer),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: texts.titleSmall!.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    prompt,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: texts.bodySmall!.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.north_east_rounded,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
