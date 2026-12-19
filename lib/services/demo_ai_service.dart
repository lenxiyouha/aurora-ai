import 'dart:async';

import '../models/ai_mode.dart';
import 'ai_service.dart';

/// A fully local, deterministic demo engine.
///
/// It lets the app be explored — and the motion design be judged — without an
/// API key. Replies stream as real incremental deltas with a thinking pause
/// and a mode-dependent cadence. Swap this class for a real [AiService] to go
/// live; nothing in the UI needs to change.
class DemoAiService implements AiService {
  DemoAiService();

  @override
  Stream<String> streamReply(AiReplyRequest request) {
    final String prompt = request.prompt.trim();
    final AiMode mode = request.mode;

    // Thinking pause (first token latency).
    final Duration think = switch (mode) {
      AiMode.deep => const Duration(milliseconds: 1150),
      AiMode.spark => const Duration(milliseconds: 780),
      AiMode.quick => const Duration(milliseconds: 420),
    };

    // Per-chunk cadence.
    final Duration cadence = switch (mode) {
      AiMode.deep => const Duration(milliseconds: 24),
      AiMode.spark => const Duration(milliseconds: 22),
      AiMode.quick => const Duration(milliseconds: 14),
    };
    final int chunkSize = switch (mode) {
      AiMode.deep => 2,
      AiMode.spark => 3,
      AiMode.quick => 5,
    };

    final String reply = _selectReply(prompt, mode);

    return _typeOut(
      reply,
      initialDelay: think,
      cadence: cadence,
      chunkSize: chunkSize,
    );
  }

  Stream<String> _typeOut(
    String text, {
    required Duration initialDelay,
    required Duration cadence,
    required int chunkSize,
  }) async* {
    await Future<void>.delayed(initialDelay);

    final List<int> runes = text.runes.toList(growable: false);
    int index = 0;
    while (index < runes.length) {
      // Vary chunk length slightly so the cadence feels alive rather than
      // metronomic, while keeping the average at [chunkSize].
      final int remaining = runes.length - index;
      final int take = (chunkSize + (index % 2 == 0 ? 1 : 0)).clamp(1, remaining);
      yield String.fromCharCodes(runes, index, index + take);
      index += take;
      await Future<void>.delayed(cadence);
    }
  }

  // ── Script library ───────────────────────────────────────────────────────

  String _selectReply(String prompt, AiMode mode) {
    final String p = prompt.toLowerCase();

    if (p.contains('苏州') || p.contains('周末') || p.contains('旅行') || p.contains('出逃')) {
      return _suzhouTrip(mode);
    }
    if (p.contains('文案') || p.contains('润色') || p.contains('发布') || p.contains('新品')) {
      return _copywriting(mode);
    }
    if (p.contains('向量') || p.contains('数据库') || p.contains('咖啡')) {
      return _vectorDatabase(mode);
    }
    if (p.contains('轻食') || p.contains('午餐') || p.contains('菜单') || p.contains('高蛋白')) {
      return _mealPlan(mode);
    }
    return _general(prompt, mode);
  }

  String _suzhouTrip(AiMode mode) {
    final StringBuffer b = StringBuffer()
      ..writeln('## 苏州 · 两天一夜松弛路线')
      ..writeln('把节奏放慢一点：每天只安排一个主场景，其余交给散步、喝茶和偶遇。')
      ..writeln()
      ..writeln('### 第一天 · 平江路与古城')
      ..writeln('- 10:00 抵达后先去双塔市集，吃一碗焖肉面垫垫肚子')
      ..writeln('- 14:00 钻进平江路的支巷，人少、桥多，适合慢慢走')
      ..writeln('- 17:30 去金鸡湖边等一场日落，晚上在李公堤吃湖鲜')
      ..writeln()
      ..writeln('### 第二天 · 园林与早茶')
      ..writeln('- 08:00 哑巴生煎配咸豆浆，早点出门避开排队')
      ..writeln('- 09:30 拙政园开门就进，逛两小时刚刚好')
      ..writeln('- 13:00 苏州博物馆本馆，记得提前一周预约')
      ..writeln()
      ..writeln('> 住哪里：临顿路或观前街附近，步行就能到大部分点位。')
      ..writeln()
      ..writeln('✦ 小贴士：园林看的是借景和留白，别赶场，留半小时坐着发呆。');
    if (mode == AiMode.deep) {
      b
        ..writeln()
        ..writeln('### 为什么这样排')
        ..writeln('- 把园林放在清晨，避开旅行团，也把最好的体力留给最值得看的景')
        ..writeln('- 古城与金鸡湖分属两种气质，一天之内既有巷子里的烟火，也有湖面的开阔')
        ..writeln('- 第二天下午留白，返程不必匆忙');
    }
    return b.toString().trimRight();
  }

  String _copywriting(AiMode mode) {
    final StringBuffer b = StringBuffer()
      ..writeln('## 更有画面感的一版')
      ..writeln('先把参数往后放，把「光」放到前面——用户买的不是镜头，是按下快门那一刻的确定感。')
      ..writeln()
      ..writeln('> 原文诊断：信息齐全，但缺少一个能被记住的画面；句子偏长，动词偏弱。')
      ..writeln()
      ..writeln('### 润色后的文案')
      ..writeln('**标题｜把傍晚，装进口袋**')
      ..writeln('按下快门前，光已经先到了。')
      ..writeln('Aurora Lens 追着最后一缕夕阳跑了 0.3 秒，把噪点留在身后，把肤色、发丝和空气里的暖意，原样交还给你。')
      ..writeln('不必等完美天气。带上它，此刻就很好看。')
      ..writeln()
      ..writeln('### 改了什么')
      ..writeln('- **新增画面锚点**：傍晚、夕阳、发丝，让读者先看见再理解')
      ..writeln('- **缩短句子**：长句拆成短句，节奏更像呼吸')
      ..writeln('- **动词更有力**：「追着光跑」「交还给你」替代抽象形容词')
      ..writeln()
      ..writeln('✦ 如果想更克制，可以把第二段收成一句：「它替你追光，你只管按下快门。」');
    if (mode == AiMode.deep) {
      b
        ..writeln()
        ..writeln('### 还可以再往哪走')
        ..writeln('- **理性版**：用一句可验证的数据替换抒情句，适合详情页首屏')
        ..writeln('- **社交版**：把标题改成问句，前三行制造悬念，末行落到产品名')
        ..writeln('- **克制版**：全篇不超过 60 字，只保留一个动词和一个画面');
    }
    return b.toString().trimRight();
  }

  String _vectorDatabase(AiMode mode) {
    final StringBuffer b = StringBuffer()
      ..writeln('## 把向量数据库想成一家「懂口味的咖啡店」')
      ..writeln('传统数据库像按菜单编号点单：你说「拿铁」，它精确找到「拿铁」。向量数据库更像一位记得你口味的咖啡师：它不记编号，只记你喜欢的「味道坐标」。')
      ..writeln()
      ..writeln('### 三个关键动作')
      ..writeln('- **嵌入（Embedding）**：把一句话、一张图变成一串数字，就像把口味写成「酸度、甜度、奶香」的坐标')
      ..writeln('- **相似度搜索**：新客人进门，咖啡师按坐标找最接近的几杯，而不是逐字比对名字')
      ..writeln('- **近似最近邻（ANN）**：客人很多时，不逐个问遍全店，而是先锁定几个最像的区域')
      ..writeln()
      ..writeln('### 它擅长什么')
      ..writeln('- 语义搜索：搜「心情不好想喝点暖的」，也能找到热可可')
      ..writeln('- 推荐与去重：相似的文章、图片、商品自动聚在一起')
      ..writeln('- 大模型记忆：让 AI 在知识库里找到「最像」的参考片段')
      ..writeln()
      ..writeln('> 一句话总结：传统数据库找「相等」，向量数据库找「相近」。');
    if (mode == AiMode.deep) {
      b
        ..writeln()
        ..writeln('### 再往里走半步')
        ..writeln('- **坐标怎么来**：由嵌入模型训练得到，语义越近，坐标距离越小')
        ..writeln('- **为什么可以很快**：HNSW 这类索引像提前画好的街区地图，只逛最可能的几条街')
        ..writeln('- **代价是什么**：近似搜索换来速度，也换来一点点召回率的取舍');
    }
    return b.toString().trimRight();
  }

  String _mealPlan(AiMode mode) {
    final StringBuffer b = StringBuffer()
      ..writeln('## 一周高蛋白轻食午餐')
      ..writeln('原则很简单：一掌蛋白质、一拳主食、两拳蔬菜，再加一勺好油脂。工作日一次备餐，10 分钟就能装盘。')
      ..writeln()
      ..writeln('### 周一至周三')
      ..writeln('- **周一**：香煎鸡胸 + 藜麦糙米 + 烤彩椒，淋柠檬橄榄油')
      ..writeln('- **周二**：黑椒牛肉粒 + 玉米鹰嘴豆 + 芝麻菜')
      ..writeln('- **周三**：照烧三文鱼 + 荞麦面 + 烫菠菜')
      ..writeln()
      ..writeln('### 周四至周五')
      ..writeln('- **周四**：虾仁滑蛋 + 全麦吐司 + 牛油果番茄')
      ..writeln('- **周五**：卤牛腱 + 杂粮饭 + 凉拌木耳黄瓜')
      ..writeln()
      ..writeln('### 周末轻一点')
      ..writeln('- **周六**：希腊酸奶碗 + 莓果 + 烤坚果 + 奇亚籽')
      ..writeln('- **周日**：豆腐味噌汤 + 毛豆 + 煎蛋 + 小份糙米')
      ..writeln()
      ..writeln('> 备餐提示：肉类周日一次煎好分装；蔬菜当天焯水，口感更脆。')
      ..writeln()
      ..writeln('✦ 加餐可选：无糖酸奶、水煮蛋或一小把原味坚果，别让下午的自己饿到失控。');
    if (mode == AiMode.deep) {
      b
        ..writeln()
        ..writeln('### 采购清单（按类别）')
        ..writeln('- **蛋白质**：鸡胸 500g、牛肉 300g、三文鱼 250g、虾仁 200g、鸡蛋 12 枚')
        ..writeln('- **主食**：藜麦、糙米、荞麦面、全麦吐司、玉米')
        ..writeln('- **蔬菜水果**：彩椒、芝麻菜、菠菜、牛油果、番茄、黄瓜、莓果');
    }
    return b.toString().trimRight();
  }

  String _general(String prompt, AiMode mode) {
    final String cleaned = prompt.replaceAll(RegExp(r'\s+'), ' ').trim();
    final String focus = cleaned.length > 30 ? '${cleaned.substring(0, 30)}…' : cleaned;
    final StringBuffer b = StringBuffer()
      ..writeln('## 先拆一下你的问题')
      ..writeln('你想解决的核心是「$focus」。我把它分成三步来看，会更容易落地。')
      ..writeln()
      ..writeln('### 可以这样推进')
      ..writeln('- **先定结果**：用一句话写下「完成后我希望看到什么」，越具体越好')
      ..writeln('- **再找约束**：时间、预算、已有资源，哪些能动、哪些不能动')
      ..writeln('- **最后做最小一步**：挑一件今天 30 分钟内能完成的事，先拿到反馈')
      ..writeln()
      ..writeln('### 两个提醒')
      ..writeln('- 别同时改三个变量，先动最影响结果的那一个')
      ..writeln('- 给每一步留出复盘时间，比一开始就追求完美更有用')
      ..writeln()
      ..writeln('> 如果你愿意补充背景或目标，我可以把这三步改写成更贴合你情况的行动清单。')
      ..writeln()
      ..writeln('✦ 我的建议：先开始，再在行动里校准方向。');
    if (mode == AiMode.deep) {
      b
        ..writeln()
        ..writeln('### 换个角度看')
        ..writeln('- **从最坏情况倒推**：如果只能完成一件事，哪一件最值得做？')
        ..writeln('- **从已有资源出发**：你手上已经有什么，可以少建一环？')
        ..writeln('- **从反馈周期判断**：哪条路径能最快告诉你「方向对不对」？');
    }
    return b.toString().trimRight();
  }
}
