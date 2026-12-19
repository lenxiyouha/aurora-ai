import 'package:material_ui/material_ui.dart';

import '../animations/expressive_entrance.dart';
import '../animations/expressive_springs.dart';
import '../models/suggestion.dart';
import '../theme/expressive_shapes.dart';
import 'expressive_pressable.dart';

/// A 2 × 2 deck of expressive prompt cards shown under the welcome message.
///
/// Cards enter with staggered springs; each tap sends its prompt directly.
class SuggestionDeck extends StatelessWidget {
  const SuggestionDeck({super.key, required this.onSelected});

  final ValueChanged<SuggestionPrompt> onSelected;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool twoColumns = constraints.maxWidth >= 310;
        final List<Widget> cards = <Widget>[
          for (int i = 0; i < kSuggestionPrompts.length; i++)
            ExpressiveEntrance(
              beginOffset: const Offset(0, 24),
              beginScale: 0.92,
              beginOpacity: 0.0,
              alignment: Alignment.bottomCenter,
              spec: ExpressiveSprings.spatial(stiffness: 400, dampingRatio: 0.68),
              delay: Duration(milliseconds: 140 + i * 65),
              child: _SuggestionCard(
                suggestion: kSuggestionPrompts[i],
                onTap: () => onSelected(kSuggestionPrompts[i]),
              ),
            ),
        ];

        final Widget grid;
        if (twoColumns) {
          grid = Column(
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: cards[0]),
                  const SizedBox(width: 10),
                  Expanded(child: cards[1]),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: cards[2]),
                  const SizedBox(width: 10),
                  Expanded(child: cards[3]),
                ],
              ),
            ],
          );
        } else {
          grid = Column(
            children: <Widget>[
              for (int i = 0; i < cards.length; i++) ...<Widget>[
                cards[i],
                if (i != cards.length - 1) const SizedBox(height: 10),
              ],
            ],
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 10),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.bolt_rounded,
                      size: 16,
                      color: scheme.tertiary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '从一个灵感开始',
                      style: texts.labelMediumEmphasized!.copyWith(
                        color: scheme.onSurfaceVariant,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              grid,
            ],
          ),
        );
      },
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.suggestion, required this.onTap});

  final SuggestionPrompt suggestion;
  final VoidCallback onTap;

  static const List<IconData> _icons = <IconData>[
    Icons.luggage_rounded,
    Icons.draw_rounded,
    Icons.coffee_rounded,
    Icons.restaurant_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();

    final (Color container, Color onContainer) = switch (suggestion.toneIndex % 4) {
      0 => (scheme.primaryContainer, scheme.onPrimaryContainer),
      1 => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      2 => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      _ => (scheme.primaryFixedDim, scheme.onPrimaryFixed),
    };

    return ExpressivePressable(
      onTap: onTap,
      scaleOnPress: 0.94,
      haptic: true,
      semanticLabel: '${suggestion.title}：${suggestion.prompt}',
      child: Container(
        height: 108,
        padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(shapes.cardRadius),
          border: Border.all(color: scheme.outlineVariant, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: container,
                    borderRadius: BorderRadius.circular(shapes.chipRadius + 3),
                  ),
                  child: Icon(
                    _icons[suggestion.iconIndex % _icons.length],
                    size: 18,
                    color: onContainer,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.arrow_outward_rounded,
                  size: 17,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
            const Spacer(),
            Text(
              suggestion.eyebrow,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: texts.labelSmall!.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              suggestion.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: texts.titleSmall!.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
