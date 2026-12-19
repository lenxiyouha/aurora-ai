import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:material_ui/material_ui.dart';

import '../animations/expressive_springs.dart';
import '../animations/spring_value_controller.dart';
import '../models/chat_message.dart';
import '../models/suggestion.dart';
import '../services/chat_controller.dart';
import 'message_bubble.dart';
import 'suggestion_deck.dart';

/// The scrollable conversation.
///
/// Rebuilds only itself when [ChatController] emits token updates. It also
/// takes care of keeping the newest message in view:
/// * new messages glide to the bottom with a spring;
/// * streaming tokens pin the list to the bottom per frame (no easing);
/// * scrolling up detaches auto-follow until the user returns to the bottom.
class MessageListView extends StatefulWidget {
  const MessageListView({
    super.key,
    required this.controller,
    required this.scrollController,
    required this.clusterHeight,
    required this.restingInset,
    required this.topPadding,
    required this.onSuggestion,
    required this.onCopy,
    required this.onRegenerate,
    required this.onToggleLike,
  });

  final ChatController controller;
  final ScrollController scrollController;

  /// Measured height of the composer cluster (toolbar + composer).
  final ValueListenable<double> clusterHeight;

  /// Bottom safe-area inset while the keyboard is hidden.
  final double restingInset;

  /// Top inset that clears the flexible app bar.
  final double topPadding;

  final ValueChanged<SuggestionPrompt> onSuggestion;
  final ValueChanged<ChatMessage> onCopy;
  final ValueChanged<ChatMessage> onRegenerate;
  final ValueChanged<ChatMessage> onToggleLike;

  @override
  State<MessageListView> createState() => _MessageListViewState();
}

class _MessageListViewState extends State<MessageListView>
    with SingleTickerProviderStateMixin {
  late final SpringValueController _scrollSpring;
  bool _gliding = false;
  bool _stickToBottom = true;
  bool _followScheduled = false;
  bool _pendingGlide = true;
  int _lastCount = 0;
  double _lastClusterHeight = 0;

  @override
  void initState() {
    super.initState();
    _scrollSpring = SpringValueController(
      vsync: this,
      spec: ExpressiveSprings.scrollGlide(),
    )..addListener(_onSpringTick);
    _lastCount = widget.controller.messages.length;
    _lastClusterHeight = widget.clusterHeight.value;
    widget.controller.addListener(_onChatChanged);
    widget.clusterHeight.addListener(_onClusterChanged);
  }

  @override
  void didUpdateWidget(MessageListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChatChanged);
      widget.controller.addListener(_onChatChanged);
      _lastCount = widget.controller.messages.length;
    }
    if (oldWidget.clusterHeight != widget.clusterHeight) {
      oldWidget.clusterHeight.removeListener(_onClusterChanged);
      widget.clusterHeight.addListener(_onClusterChanged);
      _lastClusterHeight = widget.clusterHeight.value;
    }
  }

  void _onChatChanged() {
    final List<ChatMessage> messages = widget.controller.messages;
    final int count = messages.length;
    final bool countChanged = count != _lastCount;
    _lastCount = count;

    if (countChanged) {
      _stickToBottom = true;
      _scheduleFollow(glide: true);
      return;
    }
    if (_stickToBottom && messages.isNotEmpty && messages.last.isBusy) {
      _scheduleFollow(glide: false);
    }
  }

  void _onClusterChanged() {
    final double next = widget.clusterHeight.value;
    if ((next - _lastClusterHeight).abs() < 0.5) return;
    _lastClusterHeight = next;
    if (widget.controller.messages.isNotEmpty && widget.controller.messages.last.isBusy) {
      _scheduleFollow(glide: false);
    } else if (_stickToBottom) {
      _scheduleFollow(glide: false);
    }
  }

  void _scheduleFollow({required bool glide}) {
    _pendingGlide = _pendingGlide || glide;
    if (_followScheduled) return;
    _followScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _followScheduled = false;
      final bool shouldGlide = _pendingGlide;
      _pendingGlide = false;
      if (!mounted || !_stickToBottom) return;
      if (!widget.scrollController.hasClients) return;
      final ScrollPosition position = widget.scrollController.position;
      if (!position.hasContentDimensions || !position.hasViewportDimension) return;
      final double target = position.maxScrollExtent;
      final double delta = target - position.pixels;
      if (delta.abs() < 0.75) return;

      if (shouldGlide) {
        _gliding = true;
        _scrollSpring.jumpTo(position.pixels);
        _scrollSpring.animateTo(target, spec: ExpressiveSprings.scrollGlide());
      } else {
        _gliding = false;
        _scrollSpring.stop();
        widget.scrollController.jumpTo(target);
      }
    });
  }

  void _onSpringTick() {
    if (!_gliding || !mounted || !widget.scrollController.hasClients) return;
    final ScrollPosition position = widget.scrollController.position;
    if (!position.hasContentDimensions) return;
    final double next = _scrollSpring.value.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((position.pixels - next).abs() > 0.35) {
      widget.scrollController.jumpTo(next);
    }
  }

  bool _onUserScroll(UserScrollNotification notification) {
    if (notification.direction == ScrollDirection.forward) {
      // Dragging content down (looking at older messages): release auto-follow.
      _stickToBottom = false;
      _gliding = false;
      _scrollSpring.stop();
      _pendingGlide = false;
    } else if (notification.direction == ScrollDirection.reverse) {
      final ScrollMetrics position = notification.metrics;
      if (position.maxScrollExtent - position.pixels < 48) {
        _stickToBottom = true;
      }
    }
    return false;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChatChanged);
    widget.clusterHeight.removeListener(_onClusterChanged);
    _scrollSpring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<UserScrollNotification>(
      onNotification: _onUserScroll,
      child: ValueListenableBuilder<double>(
        valueListenable: widget.clusterHeight,
        builder: (BuildContext context, double clusterHeight, _) {
          final double bottomPadding = clusterHeight + 8 + 16 + widget.restingInset;

          return AnimatedBuilder(
            animation: widget.controller,
            builder: (BuildContext context, _) {
              final ChatController controller = widget.controller;
              final List<ChatMessage> messages = controller.messages;
              final bool showSuggestions = controller.showSuggestions;

              int lastAssistantIndex = -1;
              for (int i = messages.length - 1; i >= 0; i--) {
                if (messages[i].isAssistant) {
                  lastAssistantIndex = i;
                  break;
                }
              }

              return ListView.builder(
                controller: widget.scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: EdgeInsets.only(
                  top: widget.topPadding,
                  bottom: bottomPadding,
                ),
                itemCount: messages.length + (showSuggestions ? 1 : 0),
                itemBuilder: (BuildContext context, int index) {
                  if (index >= messages.length) {
                    return SuggestionDeck(
                      key: const ValueKey<String>('suggestion-deck'),
                      onSelected: widget.onSuggestion,
                    );
                  }
                  final ChatMessage message = messages[index];
                  final bool canRegenerate =
                      index == lastAssistantIndex &&
                      message.isAssistant &&
                      !message.isBusy &&
                      !message.isWelcome &&
                      !controller.isGenerating;

                  return MessageBubble(
                    key: ValueKey<String>(message.id),
                    message: message,
                    animateEntrance: !message.isWelcome,
                    canRegenerate: canRegenerate,
                    onCopy: widget.onCopy,
                    onRegenerate: widget.onRegenerate,
                    onToggleLike: widget.onToggleLike,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
