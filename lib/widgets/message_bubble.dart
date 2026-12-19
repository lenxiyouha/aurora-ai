import 'package:m3_expressive/m3_expressive.dart' as m3x;
import 'package:material_ui/material_ui.dart';

import '../animations/expressive_entrance.dart';
import '../animations/expressive_springs.dart';
import '../models/chat_message.dart';
import '../theme/expressive_shapes.dart';
import 'aurora_mark.dart';
import 'expressive_pressable.dart';
import 'rich_message_text.dart';

/// Renders one user or assistant message.
///
/// * AI bubble: `surfaceContainerHigh`, medium radius (16dp), `onSurface` ink.
/// * User bubble: `primaryContainer`, medium radius (16dp), `onPrimaryContainer`.
/// * Entrance: spring slide from below with a touch of overshoot
///   (`k = 420, ζ = 0.66`), scale 0.92 → 1.0. Only newly created bubbles
///   animate; token updates keep the same state via the message id key.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.onCopy,
    required this.onRegenerate,
    required this.onToggleLike,
    this.animateEntrance = true,
    this.canRegenerate = false,
  });

  final ChatMessage message;
  final ValueChanged<ChatMessage> onCopy;
  final ValueChanged<ChatMessage> onRegenerate;
  final ValueChanged<ChatMessage> onToggleLike;
  final bool animateEntrance;
  final bool canRegenerate;

  static const SpringSpec _entranceSpec = SpringSpec(
    stiffness: 420,
    dampingRatio: 0.66,
  );

  String _timeLabel(DateTime time) {
    final String h = time.hour.toString().padLeft(2, '0');
    final String m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    if (message.isUser) {
      return _buildUser(context);
    }
    return _buildAssistant(context);
  }

  Widget _buildUser(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();
    final double maxWidth = MediaQuery.sizeOf(context).width * 0.80;

    final Widget bubble = Container(
      padding: const EdgeInsets.fromLTRB(16, 11, 16, 12),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(shapes.bubbleRadius),
      ),
      child: Text(
        message.text,
        style: texts.bodyLarge!.copyWith(
          color: scheme.onPrimaryContainer,
          height: 1.55,
          letterSpacing: 0.05,
        ),
      ),
    );

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: bubble,
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Text(
            '${_timeLabel(message.createdAt)} · 已送达',
            style: texts.labelSmall!.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: ExpressiveEntrance(
        animate: animateEntrance,
        beginOffset: const Offset(0, 28),
        beginScale: 0.90,
        beginOpacity: 0.0,
        alignment: Alignment.bottomRight,
        spec: _entranceSpec,
        child: Align(alignment: Alignment.centerRight, child: body),
      ),
    );
  }

  Widget _buildAssistant(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme texts = theme.textTheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();

    final bool isThinking = message.status == MessageStatus.thinking;
    final bool isStreaming = message.status == MessageStatus.streaming;
    final bool isBusy = message.isBusy;
    final bool failed = message.status == MessageStatus.failed;
    final bool stopped = message.status == MessageStatus.stopped;

    final Widget bubbleChild;
    if (isThinking) {
      bubbleChild = Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          m3x.M3LoadingIndicator(
            size: 22,
            color: scheme.primary,
            morphDuration: const Duration(milliseconds: 820),
          ),
          const SizedBox(width: 10),
          Text(
            'Aurora 正在构思…',
            style: texts.bodyMediumEmphasized!.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ],
      );
    } else {
      bubbleChild = RichMessageText(text: message.text, isStreaming: isStreaming);
    }

    final Widget bubble = Container(
      padding: EdgeInsets.fromLTRB(
        message.isWelcome ? 16 : 15,
        isThinking ? 13 : (message.isWelcome ? 16 : 14),
        message.isWelcome ? 16 : 15,
        isThinking ? 13 : (message.isWelcome ? 15 : 13),
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(shapes.bubbleRadius),
      ),
      child: bubbleChild,
    );

    Widget? footer;
    if (!isBusy && !message.isWelcome) {
      footer = Padding(
        padding: const EdgeInsets.only(top: 3, left: 2, right: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _MessageAction(
              icon: Icons.copy_rounded,
              tooltip: '复制回答',
              onTap: () => onCopy(message),
            ),
            if (canRegenerate)
              _MessageAction(
                icon: Icons.refresh_rounded,
                tooltip: '重新生成',
                onTap: () => onRegenerate(message),
              ),
            _MessageAction(
              icon: message.liked
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              tooltip: message.liked ? '取消喜欢' : '喜欢这个回答',
              active: message.liked,
              onTap: () => onToggleLike(message),
            ),
            const SizedBox(width: 4),
            Text(
              '${_timeLabel(message.createdAt)}${stopped ? ' · 已停止' : failed ? ' · 未完成' : ''}',
              style: texts.labelSmall!.copyWith(
                color: failed ? scheme.error : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      );
    }

    final Widget row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: AuroraMark(size: 26, glow: false),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              bubble,
              ?footer,
            ],
          ),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: ExpressiveEntrance(
        animate: animateEntrance,
        beginOffset: const Offset(0, 30),
        beginScale: 0.92,
        beginOpacity: 0.0,
        alignment: Alignment.bottomLeft,
        spec: _entranceSpec,
        child: row,
      ),
    );
  }
}

class _MessageAction extends StatelessWidget {
  const _MessageAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: ExpressivePressable(
        onTap: onTap,
        scaleOnPress: 0.86,
        semanticLabel: tooltip,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: 17,
            color: active ? scheme.tertiary : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
