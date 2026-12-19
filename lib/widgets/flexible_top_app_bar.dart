import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../animations/expressive_springs.dart';
import '../animations/spring_value_controller.dart';
import '../services/app_controller.dart';
import '../services/sound_service.dart';
import '../theme/expressive_shapes.dart';
import 'aurora_mark.dart';
import 'expressive_pressable.dart';

/// Aurora's flexible top app bar.
///
/// * Expanded (collapse = 0): a large brand wordmark and status line floating
///   directly on the tonal backdrop.
/// * Collapsed (collapse = 1): it shrinks, insets horizontally, gains a 28dp
///   bottom radius and turns into a frosted floating capsule.
///
/// The [collapse] value itself is spring-driven by the screen's scroll
/// listener, so the bar follows scrolling with a lively overshoot. It is read
/// through an [AnimatedBuilder]; only this bar rebuilds on scroll.
///
/// The "Aurora" wordmark also animates along Roboto Flex's variable axes:
/// resetting it pulses `wght` (690 → 840) and `wdth` (94 → 108) through a
/// spring, demonstrating dynamic variable-font motion.
class FlexibleTopAppBar extends StatefulWidget {
  const FlexibleTopAppBar({
    super.key,
    required this.collapse,
    required this.onOpenSettings,
    required this.onNewChat,
    required this.onToggleSound,
    required this.wordmarkPulse,
  });

  /// 0 = expanded, 1 = collapsed. Spring-driven by the parent.
  final ValueListenable<double> collapse;

  final VoidCallback onOpenSettings;
  final VoidCallback onNewChat;
  final VoidCallback onToggleSound;

  /// Increment to replay the variable-weight wordmark pulse.
  final int wordmarkPulse;

  @override
  State<FlexibleTopAppBar> createState() => _FlexibleTopAppBarState();
}

class _FlexibleTopAppBarState extends State<FlexibleTopAppBar>
    with SingleTickerProviderStateMixin {
  late final SpringValueController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = SpringValueController(
      vsync: this,
      initialValue: 0.0,
      spec: ExpressiveSprings.spatial(stiffness: 300, dampingRatio: 0.56),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _pulse.animateTo(
          1.0,
          spec: ExpressiveSprings.spatial(stiffness: 300, dampingRatio: 0.56),
        );
      }
    });
  }

  @override
  void didUpdateWidget(FlexibleTopAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collapse != widget.collapse) {
      // No listener wiring needed: collapse is only read in build.
    }
    if (oldWidget.wordmarkPulse != widget.wordmarkPulse) {
      _pulse.jumpTo(0.0);
      _pulse.animateTo(
        1.0,
        spec: ExpressiveSprings.spatial(stiffness: 300, dampingRatio: 0.56),
      );
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  FontWeight _weightFor(double wght) {
    return FontWeight.values[((wght / 100).round() - 1).clamp(0, 8)];
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();
    final bool soundEnabled = AppScope.of(context).soundEnabled;
    final double safeTop = MediaQuery.paddingOf(context).top;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[widget.collapse, _pulse]),
      builder: (BuildContext context, _) {
        final double c = widget.collapse.value.clamp(0.0, 1.0);
        final double pulse = _pulse.value;

        final double barHeight = safeTop + lerpDouble(102, 58, c)!;
        final double insetX = 10 * c;
        final double insetBottom = 6 * c;
        final double bgAlpha = 0.86 * c;
        final double radius = shapes.extraLarge * c;
        final double blur = 18 * c;

        final double markSize = lerpDouble(44, 32, c)!;
        final double wordSize = lerpDouble(33, 22, c)!;
        final double tracking = lerpDouble(-1.2, -0.55, c)!;
        final double pulseClamped = pulse.clamp(0.0, 1.3);
        final double wght = lerpDouble(690, 840, pulseClamped.clamp(0.0, 1.0))!;
        final double width = lerpDouble(94, 108, pulseClamped.clamp(0.0, 1.0))!;
        final TextStyle baseWordStyle = texts.headlineMediumEmphasized!.copyWith(
          fontSize: wordSize,
          height: 1.06,
          letterSpacing: tracking,
          color: scheme.onSurface,
        );
        final TextStyle wordStyle = baseWordStyle.copyWith(
          fontWeight: _weightFor(wght),
          fontVariations: <FontVariation>[
            FontVariation('wght', wght),
            FontVariation('opsz', wordSize < 26 ? 28 : 40),
            const FontVariation('GRAD', 34),
            FontVariation('wdth', width),
          ],
        );

        final double subtitleFactor = (1.0 - c).clamp(0.0, 1.0);
        final double subtitleOpacity = (1.0 - c * 1.6).clamp(0.0, 1.0);

        final double actionSize = lerpDouble(42, 36, c)!;
        final double iconSize = lerpDouble(21, 19, c)!;
        final double actionGap = lerpDouble(8, 6, c)!;

        final Widget content = Padding(
          padding: EdgeInsets.fromLTRB(16, safeTop, 14, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              AuroraMark(size: markSize),
              SizedBox(width: lerpDouble(12, 9, c)!),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Aurora',
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: wordStyle,
                    ),
                    ClipRect(
                      child: Align(
                        alignment: Alignment.topLeft,
                        heightFactor: subtitleFactor,
                        child: Opacity(
                          opacity: subtitleOpacity,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2, left: 1),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Aurora 2.5 · 表达力模式',
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                    style: texts.labelMedium!.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 6),
              _TopBarAction(
                icon: soundEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                tooltip: soundEnabled ? '关闭音效' : '开启音效',
                size: actionSize,
                iconSize: iconSize,
                onTap: widget.onToggleSound,
              ),
              SizedBox(width: actionGap),
              _TopBarAction(
                icon: Icons.tune_rounded,
                tooltip: '外观与声音',
                size: actionSize,
                iconSize: iconSize,
                onTap: widget.onOpenSettings,
              ),
              SizedBox(width: actionGap),
              _TopBarAction(
                icon: Icons.edit_rounded,
                tooltip: '开始新对话',
                size: actionSize,
                iconSize: iconSize,
                primary: true,
                onTap: widget.onNewChat,
                sound: null,
              ),
            ],
          ),
        );

        return SizedBox(
          height: barHeight,
          child: Padding(
            padding: EdgeInsets.fromLTRB(insetX, 0, insetX, insetBottom),
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(radius),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: blur,
                  sigmaY: blur,
                  tileMode: TileMode.mirror,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surface.withValues(alpha: bgAlpha),
                    border: Border(
                      bottom: BorderSide(
                        color: scheme.outlineVariant.withValues(
                          alpha: 0.55 * c,
                        ),
                        width: 1,
                      ),
                    ),
                  ),
                  child: content,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TopBarAction extends StatelessWidget {
  const _TopBarAction({
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.iconSize,
    required this.onTap,
    this.primary = false,
    this.sound,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final double iconSize;
  final VoidCallback onTap;
  final bool primary;
  final SoundCue? sound;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color background =
        primary ? scheme.primary : scheme.surfaceContainerHigh.withValues(alpha: 0.9);
    final Color foreground = primary ? scheme.onPrimary : scheme.onSurfaceVariant;

    return Tooltip(
      message: tooltip,
      child: ExpressivePressable(
        onTap: onTap,
        sound: sound,
        semanticLabel: tooltip,
        scaleOnPress: 0.92,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background,
            shape: BoxShape.circle,
            border: primary
                ? null
                : Border.all(color: scheme.outlineVariant, width: 1),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: iconSize, color: foreground),
        ),
      ),
    );
  }
}
