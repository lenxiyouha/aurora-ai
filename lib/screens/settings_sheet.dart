import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:material_ui/material_ui.dart';

import '../animations/expressive_springs.dart';
import '../animations/spring_value_controller.dart';
import '../services/app_controller.dart';
import '../services/sound_service.dart';
import '../theme/expressive_shapes.dart';
import '../widgets/expressive_pressable.dart';

/// Opens Aurora's appearance & sound settings.
///
/// The returned value is `null` when the sheet is dismissed normally, or a
/// `bool` indicating the requested keyboard-preview state (true = start,
/// false = stop) when the user flipped the preview switch.
Future<bool?> showAuroraSettingsSheet(
  BuildContext context, {
  required bool dynamicColorAvailable,
  required bool previewSupported,
  required bool previewActive,
}) {
  final ColorScheme scheme = Theme.of(context).colorScheme;
  final ExpressiveShapeTheme shapes =
      Theme.of(context).extension<ExpressiveShapeTheme>() ??
      const ExpressiveShapeTheme();

  return showModalBottomSheet<bool>(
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
    builder: (BuildContext context) => _SettingsSheet(
      dynamicColorAvailable: dynamicColorAvailable,
      previewSupported: previewSupported,
      previewActive: previewActive,
    ),
  );
}

class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet({
    required this.dynamicColorAvailable,
    required this.previewSupported,
    required this.previewActive,
  });

  final bool dynamicColorAvailable;
  final bool previewSupported;
  final bool previewActive;

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late double _speed;

  @override
  void initState() {
    super.initState();
    _speed = timeDilation;
  }

  void _setSpeed(double value) {
    setState(() => _speed = value);
    timeDilation = value;
    SoundService.instance.fire(SoundCue.toggle);
  }

  // Slow motion intentionally stays active after the sheet closes so the
  // keyboard preview can be observed at 0.5× / 0.25×. ChatScreen resets
  // `timeDilation` to 1.0 when the preview is dismissed.
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();
    final AppController app = AppScope.of(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        22 + MediaQuery.paddingOf(context).bottom,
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(shapes.medium),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '外观与声音',
                      style: texts.titleLargeEmphasized!.copyWith(
                        color: scheme.onSurface,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '让 Aurora 更贴合你的手感。',
                      style: texts.bodyMedium!.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          _SectionLabel(label: '外观', icon: Icons.palette_outlined),
          const SizedBox(height: 8),
          _ThemeModeSelector(
            value: app.themeMode,
            onChanged: (ThemeMode mode) {
              app.themeMode = mode;
              SoundService.instance.fire(SoundCue.toggle);
            },
          ),
          const SizedBox(height: 10),
          _DynamicColorCard(available: widget.dynamicColorAvailable),

          const SizedBox(height: 20),
          _SectionLabel(label: '声音与触感', icon: Icons.graphic_eq_rounded),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              children: <Widget>[
                _ToggleRow(
                  icon: Icons.volume_up_rounded,
                  iconContainer: scheme.primaryContainer,
                  iconColor: scheme.onPrimaryContainer,
                  title: '界面音效',
                  subtitle: '按压、发送、完成与键盘涌出时的轻量提示音',
                  value: app.soundEnabled,
                  onChanged: (bool v) {
                    app.soundEnabled = v;
                  },
                ),
                Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: scheme.outlineVariant,
                ),
                _ToggleRow(
                  icon: Icons.vibration_rounded,
                  iconContainer: scheme.secondaryContainer,
                  iconColor: scheme.onSecondaryContainer,
                  title: '触感反馈',
                  subtitle: '按压、键盘升起与回答完成时的 Taptic 反馈',
                  value: app.hapticsEnabled,
                  onChanged: (bool v) {
                    app.hapticsEnabled = v;
                    SoundService.instance.fire(SoundCue.tap);
                  },
                ),
              ],
            ),
          ),

          if (widget.previewSupported) ...<Widget>[
            const SizedBox(height: 20),
            _SectionLabel(label: '动效调试', icon: Icons.slow_motion_video_rounded),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: scheme.tertiaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.keyboard_alt_outlined,
                          color: scheme.onTertiaryContainer,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '键盘动效预览',
                              style: texts.titleSmall!.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '用合成键盘触发从底部“涌出”的弹簧动画，适合在模拟器或浏览器里观察过冲。',
                              style: texts.bodySmall!.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ExpressiveSwitch(
                        value: widget.previewActive,
                        semanticLabel: '键盘动效预览',
                        onChanged: (bool value) {
                          SoundService.instance.fire(SoundCue.toggle);
                          Navigator.of(context).pop(value);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Text(
                        '慢放',
                        style: texts.labelMedium!.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SpeedSelector(value: _speed, onChanged: _setSpeed),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),
          Center(
            child: Text(
              'Aurora 1.0 · Material 3 Expressive · 为 iOS 打造',
              style: texts.labelSmall!.copyWith(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 15, color: scheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMediumEmphasized!.copyWith(
              color: scheme.onSurfaceVariant,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector({required this.value, required this.onChanged});

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    const List<(ThemeMode, IconData, String)> options = <(ThemeMode, IconData, String)>[
      (ThemeMode.system, Icons.brightness_auto_rounded, '跟随系统'),
      (ThemeMode.light, Icons.light_mode_rounded, '浅色'),
      (ThemeMode.dark, Icons.dark_mode_rounded, '深色'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          for (final (ThemeMode mode, IconData icon, String label) in options)
            Expanded(
              child: _ThemeOption(
                selected: value == mode,
                icon: icon,
                label: label,
                onTap: () => onChanged(mode),
              ),
            ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatefulWidget {
  const _ThemeOption({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_ThemeOption> createState() => _ThemeOptionState();
}

class _ThemeOptionState extends State<_ThemeOption>
    with SingleTickerProviderStateMixin {
  late final SpringValueController _tint;

  @override
  void initState() {
    super.initState();
    _tint = SpringValueController(
      vsync: this,
      initialValue: widget.selected ? 1.0 : 0.0,
      spec: ExpressiveSprings.effects(),
    );
  }

  @override
  void didUpdateWidget(_ThemeOption oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      _tint.animateTo(
        widget.selected ? 1.0 : 0.0,
        spec: ExpressiveSprings.effects(),
        snapBelowTolerance: true,
      );
    }
  }

  @override
  void dispose() {
    _tint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;

    return ExpressivePressable(
      onTap: widget.onTap,
      scaleOnPress: 0.94,
      haptic: true,
      semanticLabel: widget.label,
      child: AnimatedBuilder(
        animation: _tint,
        builder: (BuildContext context, _) {
          final double t = _tint.value.clamp(0.0, 1.0);
          final Color fill = Color.lerp(
            scheme.secondaryContainer.withValues(alpha: 0.0),
            scheme.secondaryContainer,
            t,
          )!;
          final Color fg = Color.lerp(scheme.onSurfaceVariant, scheme.onSecondaryContainer, t)!;
          return Container(
            height: 42,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Color.lerp(
                  scheme.outlineVariant.withValues(alpha: 0.0),
                  scheme.outlineVariant,
                  t,
                )!,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(widget.icon, size: 17, color: fg),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: texts.labelLarge!.copyWith(
                      color: fg,
                      fontWeight: widget.selected ? FontWeight.w800 : FontWeight.w600,
                      fontVariations: <FontVariation>[
                        FontVariation('wght', widget.selected ? 760 : 560),
                        const FontVariation('opsz', 14),
                      ],
                    ),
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

class _DynamicColorCard extends StatelessWidget {
  const _DynamicColorCard({required this.available});

  final bool available;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: scheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.color_lens_outlined,
              color: scheme.onTertiaryContainer,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      '动态色彩',
                      style: texts.titleSmall!.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: available
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        available ? '壁纸取色 · 已启用' : '品牌色板',
                        style: texts.labelSmall!.copyWith(
                          color: available
                              ? scheme.onPrimaryContainer
                              : scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  available
                      ? '色板由系统壁纸提取，切换壁纸后 Aurora 会随之换色。'
                      : 'iOS 不向第三方开放壁纸取色，当前使用 Aurora 紫罗兰种子色生成完整的 Expressive 色板；在 Android 12+ 上会自动改用壁纸动态色。',
                  style: texts.bodySmall!.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.iconContainer,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconContainer;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 11),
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
                  subtitle,
                  style: texts.bodySmall!.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ExpressiveSwitch(
            value: value,
            semanticLabel: title,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// A pill switch with a spring-driven thumb (k = 500, ζ = 0.68).
///
/// Track colour and thumb colour follow an effects spring so color never
/// bounces; the thumb position itself uses a spatial spring and overshoots
/// slightly into place.
class ExpressiveSwitch extends StatefulWidget {
  const ExpressiveSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;

  @override
  State<ExpressiveSwitch> createState() => _ExpressiveSwitchState();
}

class _ExpressiveSwitchState extends State<ExpressiveSwitch>
    with TickerProviderStateMixin {
  static const double _width = 56;
  static const double _height = 34;
  static const double _thumb = 26;
  static const double _pad = 4;
  static const double _travel = _width - _pad * 2 - _thumb; // 22

  late final SpringValueController _position;
  late final SpringValueController _tint;

  @override
  void initState() {
    super.initState();
    _position = SpringValueController(
      vsync: this,
      initialValue: widget.value ? 1.0 : 0.0,
      spec: ExpressiveSprings.spatial(stiffness: 500, dampingRatio: 0.68),
    );
    _tint = SpringValueController(
      vsync: this,
      initialValue: widget.value ? 1.0 : 0.0,
      spec: ExpressiveSprings.effects(),
    );
  }

  @override
  void didUpdateWidget(ExpressiveSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _position.animateTo(
        widget.value ? 1.0 : 0.0,
        spec: ExpressiveSprings.spatial(stiffness: 500, dampingRatio: 0.68),
      );
      _tint.animateTo(
        widget.value ? 1.0 : 0.0,
        spec: ExpressiveSprings.effects(),
        snapBelowTolerance: true,
      );
    }
  }

  @override
  void dispose() {
    _position.dispose();
    _tint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      toggled: widget.value,
      label: widget.semanticLabel,
      child: ExpressivePressable(
        onTap: () => widget.onChanged(!widget.value),
        scaleOnPress: 0.92,
        haptic: false,
        semanticLabel: widget.semanticLabel,
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[_position, _tint]),
          builder: (BuildContext context, _) {
            final double p = _position.value;
            final double t = _tint.value.clamp(0.0, 1.0);
            final Color track = Color.lerp(
              scheme.surfaceContainerHighest,
              scheme.primary,
              t,
            )!;
            final Color trackBorder = Color.lerp(
              scheme.outline,
              scheme.primary,
              t,
            )!;
            final Color thumbColor = Color.lerp(
              scheme.outline,
              scheme.onPrimary,
              t,
            )!;
            final double left = _pad + _travel * p.clamp(0.0, 1.08);

            return Container(
              width: _width,
              height: _height,
              decoration: BoxDecoration(
                color: track,
                borderRadius: BorderRadius.circular(_height / 2),
                border: Border.all(color: trackBorder, width: 1),
              ),
              child: Stack(
                children: <Widget>[
                  Positioned(
                    left: left,
                    top: (_height - _thumb) / 2 - 1,
                    child: Container(
                      width: _thumb,
                      height: _thumb,
                      decoration: BoxDecoration(
                        color: thumbColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SpeedSelector extends StatelessWidget {
  const _SpeedSelector({required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextTheme texts = Theme.of(context).textTheme;
    const List<(double, String)> speeds = <(double, String)>[
      (1.0, '1×'),
      (0.5, '0.5×'),
      (0.25, '0.25×'),
    ];

    return Row(
      children: <Widget>[
        for (final (double speed, String label) in speeds)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ExpressivePressable(
                onTap: () => onChanged(speed),
                scaleOnPress: 0.93,
                haptic: true,
                semanticLabel: '动画速度 $label',
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: (value - speed).abs() < 0.01
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (value - speed).abs() < 0.01
                          ? scheme.primary
                          : scheme.outlineVariant,
                    ),
                  ),
                  child: Text(
                    label,
                    style: texts.labelLarge!.copyWith(
                      color: (value - speed).abs() < 0.01
                          ? scheme.onPrimaryContainer
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
