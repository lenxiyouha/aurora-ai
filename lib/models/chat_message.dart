/// Who authored a message.
enum ChatRole { user, assistant }

/// Lifecycle of an assistant message.
enum MessageStatus {
  /// Fully rendered.
  complete,

  /// Waiting for the first token (shows the morphing thinking indicator).
  thinking,

  /// Tokens are arriving one after another.
  streaming,

  /// The user stopped generation early.
  stopped,

  /// The request failed; [ChatMessage.text] holds a friendly explanation.
  failed,
}

/// Immutable message model rendered by the chat list.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.status = MessageStatus.complete,
    this.liked = false,
    this.isWelcome = false,
  });

  final String id;
  final ChatRole role;
  final String text;
  final DateTime createdAt;
  final MessageStatus status;
  final bool liked;

  /// Marks the seeded greeting so the UI can attach the suggestion deck.
  final bool isWelcome;

  bool get isUser => role == ChatRole.user;
  bool get isAssistant => role == ChatRole.assistant;
  bool get isBusy =>
      status == MessageStatus.thinking || status == MessageStatus.streaming;

  ChatMessage copyWith({
    String? text,
    MessageStatus? status,
    bool? liked,
    DateTime? createdAt,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      liked: liked ?? this.liked,
      isWelcome: isWelcome,
    );
  }
}
