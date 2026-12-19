import 'package:aurora_ai/models/ai_mode.dart';
import 'package:aurora_ai/models/chat_message.dart';
import 'package:aurora_ai/services/ai_service.dart';
import 'package:aurora_ai/services/demo_ai_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DemoAiService service = DemoAiService();

  test('streams the travel script as many small chunks', () async {
    final List<String> chunks = await service
        .streamReply(
          const AiReplyRequest(
            prompt: '苏州周末两天一夜怎么安排',
            mode: AiMode.quick,
            history: <ChatMessage>[],
          ),
        )
        .toList();

    expect(chunks.length, greaterThan(10));
    final String full = chunks.join();
    expect(full, startsWith('## 苏州'));
    expect(full, contains('### 第一天'));
    expect(full, contains('✦ 小贴士'));
  });

  test('routes prompts to matching scripts and is deterministic', () async {
    Future<String> reply(String prompt, AiMode mode) async {
      final List<String> chunks = await service
          .streamReply(
            AiReplyRequest(
              prompt: prompt,
              mode: mode,
              history: const <ChatMessage>[],
            ),
          )
          .toList();
      return chunks.join();
    }

    final String copywriting = await reply('帮我润色一段新品文案', AiMode.quick);
    expect(copywriting, contains('## 更有画面感的一版'));

    final String fallback = await reply('今天天气怎么样', AiMode.quick);
    expect(fallback, isNotEmpty);
    expect(fallback, isNot(equals(copywriting)));

    final String repeat = await reply('帮我润色一段新品文案', AiMode.quick);
    expect(repeat, copywriting);
  });
}
