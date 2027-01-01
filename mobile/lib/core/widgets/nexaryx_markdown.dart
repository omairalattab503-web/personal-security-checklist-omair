import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/nexaryx_colors.dart';
import '../theme/nexaryx_theme.dart';
import '../utils/link_launcher.dart';

/// Pure-Flutter Markdown renderer tailored for NEXARYX checklists & guides.
///
/// Supports headings, paragraphs, unordered/ordered lists, blockquotes,
/// fenced code blocks, tables (horizontally scrollable), horizontal rules,
/// bold/italic/code, links (internal routes & external URLs), and NEXARYX
/// inline tone markup: `==gold:text==`, `==blue:text==`, `==green:text==`, `==rose:text==`.
class NexaryxMarkdown extends StatefulWidget {
  const NexaryxMarkdown({
    super.key,
    required this.data,
    this.onInternalRoute,
    this.onExternalFailed,
    this.onExternalLinkTap,
    this.textDirection,
    this.fontSize = 15,
  });

  final String data;
  final void Function(String route)? onInternalRoute;
  final VoidCallback? onExternalFailed;
  final Future<void> Function(String url)? onExternalLinkTap;
  final TextDirection? textDirection;
  final double fontSize;

  @override
  State<NexaryxMarkdown> createState() => _NexaryxMarkdownState();
}

class _NexaryxMarkdownState extends State<NexaryxMarkdown> {
  static final _inlinePattern = RegExp(
    r'(`[^`]+`)|'
    r'(\[[^\]]+\]\([^)]+\))|'
    r'(==(gold|green|blue|rose):[^=]+==)|'
    r'(\*\*[^*]+\*\*)|'
    r'(\*[^*\n]+\*)',
  );
  static final _brPattern = RegExp(r'<br\s*/?>', caseSensitive: false);

  late List<_MdBlock> _blocks;
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void initState() {
    super.initState();
    _blocks = _parseBlocks(widget.data);
  }

  @override
  void didUpdateWidget(covariant NexaryxMarkdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _blocks = _parseBlocks(widget.data);
    }
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final dir = widget.textDirection ?? Directionality.of(context);
    return Directionality(
      textDirection: dir,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _blocks.length; i++) ...[
            if (i > 0) SizedBox(height: _blocks[i].topSpacing),
            _buildBlock(context, _blocks[i], dir),
          ],
        ],
      ),
    );
  }

  Widget _buildBlock(BuildContext context, _MdBlock block, TextDirection dir) {
    final p = NexaryxPalette.of(context);
    final bodyFont = NexaryxTheme.bodyFontOf(context);
    final displayFont = NexaryxTheme.displayFontOf(context);
    final fontSize = widget.fontSize;
    final baseStyle = TextStyle(
      fontFamily: bodyFont,
      fontSize: fontSize,
      height: 1.74,
      color: p.text,
    );

    switch (block.type) {
      case _MdBlockType.heading:
        final size = switch (block.level) {
          1 => fontSize + 9,
          2 => fontSize + 5.5,
          3 => fontSize + 2.5,
          _ => fontSize + 1,
        };
        return _richText(
          context,
          block.text,
          baseStyle.copyWith(
            fontFamily: displayFont,
            fontSize: size,
            fontWeight: block.level <= 2 ? FontWeight.w800 : FontWeight.w700,
            color: block.level <= 2 ? p.gold : p.text,
            height: 1.36,
          ),
          dir,
        );

      case _MdBlockType.paragraph:
        return _richText(context, block.text, baseStyle, dir);

      case _MdBlockType.bulletItem:
        return Padding(
          padding: const EdgeInsetsDirectional.only(start: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: fontSize * 0.55),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: p.gold, shape: BoxShape.circle),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: _richText(context, block.text, baseStyle, dir)),
            ],
          ),
        );

      case _MdBlockType.orderedItem:
        return Padding(
          padding: const EdgeInsetsDirectional.only(start: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${block.order}.',
                style: baseStyle.copyWith(color: p.gold, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              Expanded(child: _richText(context, block.text, baseStyle, dir)),
            ],
          ),
        );

      case _MdBlockType.quote:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: p.tint.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(10),
            border: BorderDirectional(
              start: BorderSide(color: p.gold, width: 3),
            ),
          ),
          child: _richText(
            context,
            block.text,
            baseStyle.copyWith(color: p.sub, fontSize: fontSize - 0.5),
            dir,
          ),
        );

      case _MdBlockType.codeBlock:
        return Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.line),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SelectableText(
                block.text,
                style: TextStyle(
                  fontFamily: NexaryxTheme.monoFamily,
                  fontSize: fontSize - 2,
                  height: 1.55,
                  color: p.text,
                ),
              ),
            ),
          ),
        );

      case _MdBlockType.rule:
        return Divider(color: p.line, height: 18);

      case _MdBlockType.table:
        final rows = block.rows;
        if (rows.isEmpty) return const SizedBox.shrink();
        final header = rows.first;
        final body = rows.skip(1).toList();
        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: p.line),
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStatePropertyAll(p.tint),
              dataRowMaxHeight: double.infinity,
              dataRowMinHeight: 42,
              horizontalMargin: 12,
              columnSpacing: 18,
              columns: [
                for (final cell in header)
                  DataColumn(
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 260),
                      child: _richText(
                        context,
                        cell,
                        baseStyle.copyWith(fontWeight: FontWeight.w700, fontSize: fontSize - 1),
                        dir,
                      ),
                    ),
                  ),
              ],
              rows: [
                for (final row in body)
                  DataRow(
                    cells: [
                      for (var c = 0; c < header.length; c++)
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 260),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: _richText(
                                context,
                                c < row.length ? row[c] : '',
                                baseStyle.copyWith(fontSize: fontSize - 1),
                                dir,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
    }
  }

  Widget _richText(
    BuildContext context,
    String raw,
    TextStyle baseStyle,
    TextDirection dir,
  ) {
    final spans = _parseInline(context, raw, baseStyle);
    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      textDirection: dir,
    );
  }

  List<InlineSpan> _parseInline(
    BuildContext context,
    String input,
    TextStyle baseStyle,
  ) {
    final p = NexaryxPalette.of(context);
    final spans = <InlineSpan>[];

    var lastIndex = 0;
    for (final match in _inlinePattern.allMatches(input)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(text: _cleanInlineText(input.substring(lastIndex, match.start))));
      }
      final token = match.group(0)!;
      if (match.group(1) != null) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: p.line),
              ),
              child: Text(
                token.substring(1, token.length - 1),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: NexaryxTheme.monoFamily,
                  fontSize: (baseStyle.fontSize ?? 15) - 2,
                  color: p.gold,
                ),
              ),
            ),
          ),
        );
      } else if (match.group(2) != null) {
        final closeBracket = token.indexOf('](');
        final label = token.substring(1, closeBracket);
        final href = token.substring(closeBracket + 2, token.length - 1).trim();
        final recognizer = TapGestureRecognizer()..onTap = () => _handleLink(href);
        _recognizers.add(recognizer);
        spans.add(
          TextSpan(
            text: label,
            style: baseStyle.copyWith(
              color: p.gold,
              decoration: TextDecoration.underline,
              decorationColor: p.gold.withValues(alpha: 0.65),
              fontWeight: FontWeight.w600,
            ),
            recognizer: recognizer,
          ),
        );
      } else if (match.group(3) != null) {
        final tone = match.group(4)!;
        final colonIdx = token.indexOf(':');
        final text = token.substring(colonIdx + 1, token.length - 2);
        spans.add(
          TextSpan(
            text: text,
            style: baseStyle.copyWith(
              color: p.toneColor(tone),
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      } else if (match.group(5) != null) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      } else if (match.group(6) != null) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }
      lastIndex = match.end;
    }

    if (lastIndex < input.length) {
      spans.add(TextSpan(text: _cleanInlineText(input.substring(lastIndex))));
    }
    return spans;
  }

  String _cleanInlineText(String text) {
    return text
        .replaceAll(_brPattern, '\n')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"');
  }

  void _handleLink(String href) async {
    if (href.startsWith('/checklist') || href.startsWith('/article')) {
      widget.onInternalRoute?.call(href);
      return;
    }
    if (widget.onExternalLinkTap != null) {
      await widget.onExternalLinkTap!(href);
      return;
    }
    final ok = await LinkLauncher.openExternal(href);
    if (!ok) widget.onExternalFailed?.call();
  }
}

enum _MdBlockType { heading, paragraph, bulletItem, orderedItem, quote, codeBlock, rule, table }

class _MdBlock {
  const _MdBlock({
    required this.type,
    this.text = '',
    this.level = 0,
    this.order = 0,
    this.rows = const [],
    this.topSpacing = 10,
  });

  final _MdBlockType type;
  final String text;
  final int level;
  final int order;
  final List<List<String>> rows;
  final double topSpacing;
}

final _ruleRe = RegExp(r'^(-{3,}|\*{3,}|_{3,})$');
final _headingRe = RegExp(r'^(#{1,6})\s+(.+)$');
final _tableSepRe = RegExp(r'^\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)+\|?$');
final _quotePrefixRe = RegExp(r'^>\s?');
final _bulletRe = RegExp(r'^[-*+]\s+(.+)$');
final _bulletPrefixRe = RegExp(r'^[-*+]\s+');
final _orderedRe = RegExp(r'^(\d+)\.\s+(.+)$');
final _orderedPrefixRe = RegExp(r'^\d+\.\s+');

List<_MdBlock> _parseBlocks(String source) {
  final normalized = source.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  final blocks = <_MdBlock>[];
  var i = 0;

  while (i < lines.length) {
    final rawLine = lines[i];
    final line = rawLine.trim();

    if (line.isEmpty) {
      i++;
      continue;
    }

    // Fenced code block
    if (line.startsWith('```')) {
      final buffer = <String>[];
      i++;
      while (i < lines.length && !lines[i].trim().startsWith('```')) {
        buffer.add(lines[i]);
        i++;
      }
      if (i < lines.length) i++;
      blocks.add(_MdBlock(type: _MdBlockType.codeBlock, text: buffer.join('\n'), topSpacing: 12));
      continue;
    }

    // Horizontal rule
    if (_ruleRe.hasMatch(line)) {
      blocks.add(const _MdBlock(type: _MdBlockType.rule, topSpacing: 10));
      i++;
      continue;
    }

    // Heading
    final headingMatch = _headingRe.firstMatch(line);
    if (headingMatch != null) {
      final level = headingMatch.group(1)!.length;
      final text = headingMatch.group(2)!.trim();
      blocks.add(
        _MdBlock(
          type: _MdBlockType.heading,
          level: level,
          text: text,
          topSpacing: level <= 2 ? 18 : 14,
        ),
      );
      i++;
      continue;
    }

    // Markdown table
    if (line.contains('|') &&
        i + 1 < lines.length &&
        _tableSepRe.hasMatch(lines[i + 1].trim())) {
      final rows = <List<String>>[_splitTableRow(line)];
      i += 2; // Skip header + separator
      while (i < lines.length && lines[i].trim().contains('|') && lines[i].trim().isNotEmpty) {
        rows.add(_splitTableRow(lines[i].trim()));
        i++;
      }
      blocks.add(_MdBlock(type: _MdBlockType.table, rows: rows, topSpacing: 12));
      continue;
    }

    // Blockquote
    if (line.startsWith('>')) {
      final buffer = <String>[];
      while (i < lines.length && lines[i].trim().startsWith('>')) {
        buffer.add(lines[i].trim().replaceFirst(_quotePrefixRe, ''));
        i++;
      }
      blocks.add(_MdBlock(type: _MdBlockType.quote, text: buffer.join(' ').trim(), topSpacing: 12));
      continue;
    }

    // Unordered list item
    final bulletMatch = _bulletRe.firstMatch(line);
    if (bulletMatch != null) {
      blocks.add(_MdBlock(type: _MdBlockType.bulletItem, text: bulletMatch.group(1)!.trim(), topSpacing: 7));
      i++;
      continue;
    }

    // Ordered list item
    final orderedMatch = _orderedRe.firstMatch(line);
    if (orderedMatch != null) {
      blocks.add(
        _MdBlock(
          type: _MdBlockType.orderedItem,
          order: int.tryParse(orderedMatch.group(1)!) ?? 1,
          text: orderedMatch.group(2)!.trim(),
          topSpacing: 7,
        ),
      );
      i++;
      continue;
    }

    // Paragraph (join contiguous plain lines)
    final buffer = <String>[line];
    i++;
    while (i < lines.length) {
      final next = lines[i].trim();
      if (next.isEmpty ||
          next.startsWith('#') ||
          next.startsWith('```') ||
          next.startsWith('>') ||
          _bulletPrefixRe.hasMatch(next) ||
          _orderedPrefixRe.hasMatch(next) ||
          _ruleRe.hasMatch(next)) {
        break;
      }
      if (next.contains('|') &&
          i + 1 < lines.length &&
          _tableSepRe.hasMatch(lines[i + 1].trim())) {
        break;
      }
      buffer.add(next);
      i++;
    }
    blocks.add(_MdBlock(type: _MdBlockType.paragraph, text: buffer.join(' '), topSpacing: 10));
  }

  return blocks;
}

List<String> _splitTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return trimmed.split('|').map((c) => c.trim()).toList();
}
