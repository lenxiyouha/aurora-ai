import 'package:flutter/foundation.dart';

/// A starter prompt shown in the welcome suggestion deck.
@immutable
class SuggestionPrompt {
  const SuggestionPrompt({
    required this.eyebrow,
    required this.title,
    required this.prompt,
    required this.iconIndex,
    required this.toneIndex,
  });

  /// Short category label, e.g. "规划".
  final String eyebrow;

  /// Card headline, e.g. "周末出逃计划".
  final String title;

  /// Full prompt sent to the assistant.
  final String prompt;

  /// Selects an icon in the UI layer.
  final int iconIndex;

  /// Selects a tonal container (primary / secondary / tertiary / surface).
  final int toneIndex;
}

const List<SuggestionPrompt> kSuggestionPrompts = <SuggestionPrompt>[
  SuggestionPrompt(
    eyebrow: '规划 · PLAN',
    title: '周末出逃计划',
    prompt: '帮我安排苏州两天一夜的松弛行程',
    iconIndex: 0,
    toneIndex: 0,
  ),
  SuggestionPrompt(
    eyebrow: '表达 · WRITE',
    title: '润色发布文案',
    prompt: '把这段新品发布文案改得更有画面感',
    iconIndex: 1,
    toneIndex: 1,
  ),
  SuggestionPrompt(
    eyebrow: '理解 · LEARN',
    title: '用咖啡讲懂向量库',
    prompt: '用一杯咖啡解释什么是向量数据库',
    iconIndex: 2,
    toneIndex: 2,
  ),
  SuggestionPrompt(
    eyebrow: '生活 · LIVE',
    title: '一周高蛋白午餐',
    prompt: '给我一份高蛋白轻食的一周午餐菜单',
    iconIndex: 3,
    toneIndex: 3,
  ),
];
