import '../models/ai_mode.dart';
import '../models/chat_message.dart';

/// A single request to the assistant.
class AiReplyRequest {
  const AiReplyRequest({
    required this.prompt,
    required this.mode,
    required this.history,
  });

  final String prompt;
  final AiMode mode;

  /// Conversation so far, including the latest user message.
  final List<ChatMessage> history;
}

/// Contract for any reply provider (demo engine, SSE proxy, on-device model…).
///
/// The returned stream emits incremental text deltas. Cancelling the
/// subscription must stop generation; `async*` implementations do this
/// automatically at their next `await`.
abstract interface class AiService {
  Stream<String> streamReply(AiReplyRequest request);
}
