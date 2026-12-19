import 'package:material_ui/material_ui.dart';

import '../theme/expressive_shapes.dart';
import 'streaming_cursor.dart';

/// Converts Aurora's lightweight message markup into plain text (for the
/// clipboard).
String richMessageToPlainText(String markup) {
  final List<String> output = <String>[];
  for (final String raw in markup.replaceAll('\r\n', '\n').split('\n')) {
    String line = raw.trimRight();
    if (line.trim().isEmpty) {
      output.add('');
      continue;
    }
    line = line.trimLeft();
    line = line.replaceFirst(RegExp(r'^(#{2,3}|>|✦)\s+'), '');
    if (line.startsWith('- ')) {
      line = '• ${line.substring(2)}';
    }
    line = line.replaceAll('**', '');
    output.add(line);
  }
  return output.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
}

/// Lightweight renderer for Aurora's message markup.
///
/// Supported block syntax:
/// * `## `   → hero heading
/// * `### `  → section heading with a tonal accent bar
/// * `- `    → bullet with an expressive rounded-dot marker
/// * `> `    → tonal quote card (`primaryContainer`)
/// * `✦ `    → tip card (`tertiaryContainer`)
/// * blank  → vertical rhythm
///
/// Inline syntax: `**bold**`. Unclosed bold markers are hidden while a reply
/// is still streaming, and a [StreamingCursor] is appended to the last block.
class RichMessageText extends StatelessWidget {
  const RichMessageText({
    super.key,
    required this.text,
    this.isStreaming = false,
  });

  final String text;
  final bool isStreaming;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final ExpressiveShapeTheme shapes =
        theme.extension<ExpressiveShapeTheme>() ?? const ExpressiveShapeTheme();
    final TextTheme texts = theme.textTheme;

    final List<String> lines = text.replaceAll('\r\n', '\n').split('\n');
    final List<Widget> blocks = <Widget>[];
    int bulletIndex = 0;
    bool cursorPlaced = false;
    bool seenContent = false;

    // Trailing blank lines while streaming should not create dead space; the
    // cursor is rendered after the last real block instead.
    int lastContentIndex = lines.length - 1;
    while (lastContentIndex >= 0 && lines[lastContentIndex].trim().isEmpty) {
      lastContentIndex--;
    }

    for (int i = 0; i <= lastContentIndex; i++) {
      final String raw = lines[i];
      final String line = raw.trimRight();
      final bool isLastContent = i == lastContentIndex;
      final bool wantsCursor = isStreaming && isLastContent;

      if (line.trim().isEmpty) {
        if (seenContent) blocks.add(const SizedBox(height: 8));
        continue;
      }

      if (line.startsWith('## ')) {
        final String content = line.substring(3).trim();
        blocks.add(
          Padding(
            padding: EdgeInsets.only(top: seenContent ? 10 : 0, bottom: 6),
            child: _InlineText(
              source: content,
              cursor: wantsCursor,
              style: texts.titleLargeEmphasized!.copyWith(
                color: scheme.onSurface,
                fontSize: 22.5,
                height: 1.28,
                letterSpacing: -0.35,
              ),
              strongColor: scheme.primary,
            ),
          ),
        );
        if (wantsCursor) cursorPlaced = true;
      } else if (line.startsWith('### ')) {
        final String content = line.substring(4).trim();
        blocks.add(
          Padding(
            padding: EdgeInsets.only(top: seenContent ? 8 : 0, bottom: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: 4,
                  height: 16,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _InlineText(
                    source: content,
                    cursor: wantsCursor,
                    style: texts.titleMediumEmphasized!.copyWith(
                      color: scheme.onSurface,
                      height: 1.35,
                      letterSpacing: 0.0,
                    ),
                    strongColor: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
        );
        if (wantsCursor) cursorPlaced = true;
      } else if (line.startsWith('- ')) {
        final String content = line.substring(2).trim();
        final Color dotColor =
            bulletIndex.isEven ? scheme.primary : scheme.tertiary;
        bulletIndex++;
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 9, left: 2, right: 10),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: dotColor,
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                ),
                Expanded(
                  child: _InlineText(
                    source: content,
                    cursor: wantsCursor,
                    style: _bodyStyle(texts, scheme),
                    strongColor: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        );
        if (wantsCursor) cursorPlaced = true;
      } else if (line.startsWith('> ')) {
        final String content = line.substring(2).trim();
        final TextStyle quoteStyle = texts.bodyMedium!.copyWith(
          color: scheme.onPrimaryContainer,
          height: 1.58,
          letterSpacing: 0.05,
          fontWeight: FontWeight.w600,
        );
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 6),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(shapes.medium),
              ),
              child: _InlineText(
                source: content,
                cursor: wantsCursor,
                style: quoteStyle,
                strongColor: scheme.onPrimaryContainer,
                cursorColor: scheme.onPrimaryContainer,
              ),
            ),
          ),
        );
        if (wantsCursor) cursorPlaced = true;
      } else if (line.startsWith('✦ ')) {
        final String content = line.substring(2).trim();
        final TextStyle tipStyle = texts.bodyMedium!.copyWith(
          color: scheme.onTertiaryContainer,
          height: 1.55,
          letterSpacing: 0.05,
          fontWeight: FontWeight.w600,
        );
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 2),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(shapes.medium),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 1.5),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 17,
                      color: scheme.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _InlineText(
                      source: content,
                      cursor: wantsCursor,
                      style: tipStyle,
                      strongColor: scheme.onTertiaryContainer,
                      cursorColor: scheme.onTertiaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        if (wantsCursor) cursorPlaced = true;
      } else {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: _InlineText(
              source: line.trim(),
              cursor: wantsCursor,
              style: _bodyStyle(texts, scheme),
              strongColor: scheme.onSurface,
            ),
          ),
        );
        if (wantsCursor) cursorPlaced = true;
      }
      seenContent = true;
    }

    if (isStreaming && !cursorPlaced) {
      blocks.add(
        Padding(
          padding: EdgeInsets.only(top: seenContent ? 4 : 0),
          child: const StreamingCursor(),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: blocks,
    );
  }

  static TextStyle _bodyStyle(TextTheme texts, ColorScheme scheme) {
    return texts.bodyLarge!.copyWith(
      color: scheme.onSurface,
      fontSize: 15.5,
      height: 1.64,
      letterSpacing: 0.05,
      fontWeight: FontWeight.w400,
    );
  }
}

/// Parses `**bold**` inline spans and appends the morphing cursor.
class _InlineText extends StatelessWidget {
  const _InlineText({
    required this.source,
    required this.style,
    required this.cursor,
    this.strongColor,
    this.cursorColor,
  });

  final String source;
  final TextStyle style;
  final bool cursor;
  final Color? strongColor;
  final Color? cursorColor;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(children: _spans(Theme.of(context).colorScheme)),
      style: style,
      softWrap: true,
    );
  }

  List<InlineSpan> _spans(ColorScheme scheme) {
    String value = source;
    // Hide a dangling opening `**` while streaming (or malformed bold in a
    // finished reply) so raw markup never flashes on screen.
    final int markerIndex = value.lastIndexOf('**');
    if (markerIndex != -1) {
      final bool odd = RegExp(r'\*\*').allMatches(value).length.isOdd;
      if (odd) value = value.substring(0, markerIndex);
    }

    final List<InlineSpan> spans = <InlineSpan>[];
    final RegExp bold = RegExp(r'\*\*(.+?)\*\*');
    int cursorIndex = 0;
    for (final RegExpMatch match in bold.allMatches(value)) {
      if (match.start > cursorIndex) {
        spans.add(TextSpan(text: value.substring(cursorIndex, match.start)));
      }
      final String strongText = match.group(1) ?? '';
      final double wght = 720;
      spans.add(
        TextSpan(
          text: strongText,
          style: style.copyWith(
            color: strongColor,
            fontWeight: FontWeight.w700,
            fontVariations: <FontVariation>[
              FontVariation('wght', wght),
              FontVariation('opsz', style.fontSize ?? 16),
              const FontVariation('GRAD', 26),
            ],
          ),
        ),
      );
      cursorIndex = match.end;
    }
    if (cursorIndex < value.length) {
      spans.add(TextSpan(text: value.substring(cursorIndex)));
    }

    if (cursor) {
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.only(left: 3),
            child: StreamingCursor(color: cursorColor),
          ),
        ),
      );
    }
    return spans;
  }
}
