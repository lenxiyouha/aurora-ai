import 'dart:async';

import 'package:aurora_ai/models/ai_mode.dart';
import 'package:aurora_ai/models/chat_message.dart';
import 'package:aurora_ai/services/ai_service.dart';
import 'package:aurora_ai/services/chat_controller.dart';
import 'package:aurora_ai/services/sound_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lets each test drive the model's output one delta at a time.
class _FakeAiService implements AiService {
  final List<AiReplyRequest> requests = <AiReplyRequest>[];
  final List<StreamController<String>> controllers =
      <StreamController<String>>[];

  StreamController<String> get latest => controllers.last;

  @override
  Stream<String> streamReply(AiReplyRequest request) {
    requests.add(request);
    final StreamController<String> controller = StreamController<String>();
    controllers.add(controller);
    return controller.stream;
  }

  Future<void> dispose() async {
    for (final StreamController<String> controller in controllers) {
      if (!controller.isClosed) await controller.close();
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeAiService fake;
  late ChatController controller;

  setUp(() {
    SoundService.instance.enabled = false;
    fake = _FakeAiService();
    controller = ChatController(aiService: fake);
  });

  tearDown(() async {
    controller.dispose();
    await fake.dispose();
  });

  test('starts with a welcome message and suggestion prompts', () {
    expect(controller.messages, hasLength(1));
    expect(controller.messages.first.isWelcome, isTrue);
    expect(controller.messages.first.text, contains('Aurora'));
    expect(controller.showSuggestions, isTrue);
    expect(controller.suggestions, isNotEmpty);
    expect(controller.isGenerating, isFalse);
  });

  test('streams deltas into a single assistant message', () async {
    controller.send('你好');
    expect(fake.requests, hasLength(1));
    expect(fake.requests.first.prompt, '你好');
    expect(controller.messages, hasLength(3));
    expect(controller.messages[1].isUser, isTrue);
    expect(controller.messages[2].status, MessageStatus.thinking);
    expect(controller.isGenerating, isTrue);
    expect(controller.showSuggestions, isFalse);

    fake.latest.add('第一段');
    await pumpEventQueue();
    expect(controller.messages.last.text, '第一段');
    expect(controller.messages.last.status, MessageStatus.streaming);

    fake.latest.add('，接着写');
    await pumpEventQueue();
    expect(controller.messages.last.text, '第一段，接着写');

    await fake.latest.close();
    await pumpEventQueue();
    expect(controller.messages.last.status, MessageStatus.complete);
    expect(controller.isGenerating, isFalse);
  });

  test('ignores blank prompts and concurrent sends', () async {
    controller.send('   ');
    expect(fake.requests, isEmpty);

    controller.send('第一条');
    controller.send('第二条');
    expect(fake.requests, hasLength(1));
    fake.latest.add('收到');
    await fake.latest.close();
    await pumpEventQueue();
    expect(controller.messages.last.status, MessageStatus.complete);
  });

  test('stop keeps the partial text and ends generation', () async {
    controller.send('写一段');
    fake.latest.add('已经写到这里');
    await pumpEventQueue();

    controller.stop();
    expect(controller.isGenerating, isFalse);
    expect(controller.messages.last.status, MessageStatus.stopped);
    expect(controller.messages.last.text, '已经写到这里');

    // Late deltas from the cancelled stream are ignored.
    fake.latest.add('不应出现');
    await pumpEventQueue();
    expect(controller.messages.last.text, '已经写到这里');
  });

  test('stop before any token leaves a readable placeholder', () async {
    controller.send('等一下');
    controller.stop();
    expect(controller.messages.last.status, MessageStatus.stopped);
    expect(controller.messages.last.text, isNotEmpty);
  });

  test('stream errors surface a retryable failed message', () async {
    controller.send('会出错');
    fake.latest.addError(StateError('network down'));
    await pumpEventQueue();

    expect(controller.messages.last.status, MessageStatus.failed);
    expect(controller.messages.last.text, contains('没有完成'));
    expect(controller.isGenerating, isFalse);
  });

  test('a stream that completes empty marks the reply failed', () async {
    controller.send('空回复');
    await fake.latest.close();
    await pumpEventQueue();

    expect(controller.messages.last.status, MessageStatus.failed);
    expect(controller.isGenerating, isFalse);
  });

  test('regenerate re-runs only the newest assistant message', () async {
    controller.send('原问题');
    fake.latest.add('旧回答');
    await fake.latest.close();
    await pumpEventQueue();
    final String oldId = controller.messages.last.id;

    controller.regenerate(oldId);
    expect(fake.requests, hasLength(2));
    expect(fake.requests.last.prompt, '原问题');
    expect(controller.messages, hasLength(3));
    expect(controller.messages.last.id, isNot(oldId));
    expect(controller.messages.last.status, MessageStatus.thinking);

    fake.latest.add('新回答');
    await fake.latest.close();
    await pumpEventQueue();
    expect(controller.messages.last.text, '新回答');
    expect(controller.messages.last.status, MessageStatus.complete);

    // Older assistant messages are not regenerable.
    controller.regenerate(oldId);
    expect(fake.requests, hasLength(2));
  });

  test('mode changes are forwarded to the next request', () async {
    controller.setMode(AiMode.deep);
    expect(controller.modeNotifier.value, AiMode.deep);

    controller.send('换个模式');
    expect(fake.requests.last.mode, AiMode.deep);
    await fake.latest.close();
    await pumpEventQueue();
  });

  test('newChat resets the conversation and cancels pending work', () async {
    controller.send('马上清空');
    fake.latest.add('一半');
    await pumpEventQueue();

    controller.newChat();
    expect(controller.messages, hasLength(1));
    expect(controller.messages.first.isWelcome, isTrue);
    expect(controller.isGenerating, isFalse);
    expect(controller.showSuggestions, isTrue);

    fake.latest.add('迟到');
    await pumpEventQueue();
    expect(controller.messages, hasLength(1));
    expect(controller.messages.first.isWelcome, isTrue);
  });

  test('likes apply only to real assistant answers', () async {
    controller.toggleLike(controller.messages.first.id);
    expect(controller.messages.first.liked, isFalse);

    controller.send('点个赞');
    await fake.latest.close();
    await pumpEventQueue();
    final String id = controller.messages.last.id;

    controller.toggleLike(id);
    expect(controller.messages.last.liked, isTrue);
    controller.toggleLike(id);
    expect(controller.messages.last.liked, isFalse);
  });
}
