import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models/ai_mode.dart';
import '../models/chat_message.dart';
import '../models/suggestion.dart';
import 'ai_service.dart';
import 'aurora_haptics.dart';
import 'sound_service.dart';

/// Owns the conversation, streaming lifecycle and mode selection.
///
/// Token updates call [notifyListeners] so the message list can repaint. The
/// composer and top bar never listen to this controller's token stream: they
/// subscribe only to [generatingNotifier] and [modeNotifier].
class ChatController extends ChangeNotifier {
  ChatController({required AiService aiService, AiMode initialMode = AiMode.spark})
    : _ai = aiService {
    modeNotifier = ValueNotifier<AiMode>(initialMode);
    generatingNotifier = ValueNotifier<bool>(false);
    _seedWelcome();
  }

  static const String welcomeText =
      '## 晚上好，我是 Aurora ✦\n'
      '把想法交给我——规划一次出发、打磨一段文字，或者弄懂一个复杂概念，我都会陪你把问题想得更清楚。';

  final AiService _ai;
  final List<ChatMessage> _messages = <ChatMessage>[];

  /// Rebuilds only the send / stop button.
  late final ValueNotifier<bool> generatingNotifier;

  /// Rebuilds only the floating mode toolbar.
  late final ValueNotifier<AiMode> modeNotifier;

  StreamSubscription<String>? _subscription;
  int _idCounter = 0;
  int _generation = 0;
  bool _disposed = false;

  bool get isGenerating => generatingNotifier.value;
  AiMode get mode => modeNotifier.value;

  /// Unmodifiable live view — no copy is allocated per token.
  late final UnmodifiableListView<ChatMessage> messages =
      UnmodifiableListView<ChatMessage>(_messages);

  bool get showSuggestions =>
      _messages.length == 1 && _messages.first.isWelcome && !isGenerating;

  List<SuggestionPrompt> get suggestions => kSuggestionPrompts;

  void _seedWelcome() {
    _messages
      ..clear()
      ..add(
        ChatMessage(
          id: _nextId('welcome'),
          role: ChatRole.assistant,
          text: welcomeText,
          createdAt: DateTime.now(),
          isWelcome: true,
        ),
      );
  }

  String _nextId(String prefix) => '$prefix-${_idCounter++}';

  void setMode(AiMode value) {
    if (modeNotifier.value == value) return;
    modeNotifier.value = value;
    SoundService.instance.fire(SoundCue.toggle);
  }

  // ── Sending ──────────────────────────────────────────────────────────────

  /// Appends the user's message and starts a streamed assistant reply.
  void send(String raw) {
    final String text = raw.trim();
    if (text.isEmpty || isGenerating) return;

    _messages.add(
      ChatMessage(
        id: _nextId('user'),
        role: ChatRole.user,
        text: text,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    _startReply(text);
  }

  void sendSuggestion(SuggestionPrompt suggestion) => send(suggestion.prompt);

  void _startReply(String prompt) {
    final String assistantId = _nextId('assistant');
    _messages.add(
      ChatMessage(
        id: assistantId,
        role: ChatRole.assistant,
        text: '',
        createdAt: DateTime.now(),
        status: MessageStatus.thinking,
      ),
    );

    final int generation = ++_generation;
    _setGenerating(true);
    notifyListeners();

    final List<ChatMessage> history = List<ChatMessage>.unmodifiable(
      _messages.where((ChatMessage m) => m.id != assistantId),
    );

    final Stream<String> stream = _ai.streamReply(
      AiReplyRequest(prompt: prompt, mode: mode, history: history),
    );

    final StringBuffer buffer = StringBuffer();
    bool firstDelta = false;

    _subscription?.cancel();
    _subscription = stream.listen(
      (String delta) {
        if (_disposed || generation != _generation) return;
        if (!firstDelta) {
          firstDelta = true;
          SoundService.instance.fire(SoundCue.receive);
        }
        buffer.write(delta);
        _replace(
          assistantId,
          (ChatMessage m) => m.copyWith(
            text: buffer.toString(),
            status: MessageStatus.streaming,
          ),
        );
        if (delta.trim().isNotEmpty) {
          SoundService.instance.fire(SoundCue.tick);
        }
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        if (_disposed || generation != _generation) return;
        _replace(
          assistantId,
          (ChatMessage m) => m.copyWith(
            text: '连接好像打了个盹，这次回答没有完成。点一下「重新生成」再试一次吧。',
            status: MessageStatus.failed,
          ),
        );
        _finishGeneration(generation);
        SoundService.instance.fire(SoundCue.error);
        notifyListeners();
      },
      onDone: () {
        if (_disposed || generation != _generation) return;
        if (buffer.isEmpty) {
          _replace(
            assistantId,
            (ChatMessage m) => m.copyWith(
              text: '我暂时没有想出合适的回答，换个说法再问我一次？',
              status: MessageStatus.failed,
            ),
          );
        } else {
          _replace(
            assistantId,
            (ChatMessage m) => m.copyWith(status: MessageStatus.complete),
          );
        }
        _finishGeneration(generation);
        SoundService.instance.fire(SoundCue.complete);
        AuroraHaptics.success();
        notifyListeners();
      },
      cancelOnError: true,
    );
  }

  void _finishGeneration(int generation) {
    if (generation != _generation) return;
    _subscription = null;
    _setGenerating(false);
  }

  void _setGenerating(bool value) {
    if (generatingNotifier.value == value) return;
    generatingNotifier.value = value;
  }

  // ── Stopping / regenerating / resetting ─────────────────────────────────

  /// Stops the current stream, keeping whatever text has arrived so far.
  void stop() {
    if (!isGenerating) return;
    _generation++;
    _subscription?.cancel();
    _subscription = null;

    for (int i = _messages.length - 1; i >= 0; i--) {
      final ChatMessage message = _messages[i];
      if (message.isAssistant && message.isBusy) {
        _messages[i] = message.copyWith(
          text: message.text.isEmpty ? '已停止生成。' : message.text,
          status: MessageStatus.stopped,
        );
        break;
      }
    }
    _setGenerating(false);
    SoundService.instance.fire(SoundCue.settle);
    AuroraHaptics.tap();
    notifyListeners();
  }

  /// Re-runs the latest assistant answer from scratch.
  void regenerate(String assistantMessageId) {
    if (isGenerating) return;
    final int index = _messages.indexWhere(
      (ChatMessage m) => m.id == assistantMessageId,
    );
    if (index < 0 || !_messages[index].isAssistant) return;

    // Only the newest assistant message can be regenerated.
    final bool isLast = _messages
        .skip(index + 1)
        .every((ChatMessage m) => !m.isAssistant);
    if (!isLast) return;

    String? prompt;
    for (int i = index - 1; i >= 0; i--) {
      if (_messages[i].isUser) {
        prompt = _messages[i].text;
        break;
      }
    }
    if (prompt == null) return;

    _messages.removeRange(index, _messages.length);
    notifyListeners();
    _startReply(prompt);
  }

  /// Clears the conversation and restores the welcome state.
  void newChat() {
    _generation++;
    _subscription?.cancel();
    _subscription = null;
    _setGenerating(false);
    _seedWelcome();
    notifyListeners();
  }

  void toggleLike(String messageId) {
    final int index = _messages.indexWhere((ChatMessage m) => m.id == messageId);
    if (index < 0) return;
    final ChatMessage message = _messages[index];
    if (!message.isAssistant || message.isWelcome) return;
    _messages[index] = message.copyWith(liked: !message.liked);
    if (!message.liked) AuroraHaptics.tap();
    notifyListeners();
  }

  void _replace(String id, ChatMessage Function(ChatMessage) transform) {
    final int index = _messages.indexWhere((ChatMessage m) => m.id == id);
    if (index < 0) return;
    _messages[index] = transform(_messages[index]);
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _subscription?.cancel();
    generatingNotifier.dispose();
    modeNotifier.dispose();
    super.dispose();
  }
}
