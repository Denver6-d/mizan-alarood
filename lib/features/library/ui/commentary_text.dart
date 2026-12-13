/// The text of a commentary as it is read: the commentator's prose as it
/// is, the verses he quotes set as verses, the Qur'an he quotes in its
/// brackets, and the editors' tags (a meter, a sura and verse) small.
library;

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import 'library_widgets.dart';

/// A piece of a commentary: a paragraph of prose, or a quoted verse.
sealed class CommentaryBlock {
  const CommentaryBlock();
}

class CommentaryProse extends CommentaryBlock {
  const CommentaryProse(this.spans);

  final List<CommentarySpan> spans;
}

class CommentaryVerse extends CommentaryBlock {
  const CommentaryVerse(this.sadr, this.ajuz, {this.meter});

  final String sadr;
  final String ajuz;

  /// The meter the editor named before it («[الطويل]»), when there is one.
  final String? meter;
}

enum SpanKind { text, quran, reference, meter }

class CommentarySpan {
  const CommentarySpan(this.kind, this.text);

  final SpanKind kind;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is CommentarySpan && other.kind == kind && other.text == text;

  @override
  int get hashCode => Object.hash(kind, text);

  @override
  String toString() => '$kind($text)';
}

const String _meters =
    'الطويل|البسيط|الكامل|الوافر|الخفيف|السريع|المتقارب|المنسرح|المديد|'
    'الهزج|المتدارك|المجتث|المضارع|المقتضب|الرجز|الرمل';

/// «[الطويل]», «[من مجزوء الكامل]».
final RegExp _meter = RegExp(
  r'\[\s*(?:من\s+)?(?:(?:مجزوء|مشطور|منهوك)\s+)?(?:' + _meters + r')\s*\]',
);

/// «[المؤمنون: 99]», «[البقرة: 15 - 16]».
final RegExp _reference = RegExp(
  r'\[[^\[\]0-9٠-٩]{2,30}:\s*[0-9٠-٩]+(?:\s*[-–،,]\s*[0-9٠-٩]+)*\s*\]',
);

/// «{وعرضنا جهنم يومئذ للكافرين عرضا}».
final RegExp _quran = RegExp(r'\{([^{}]+)\}');

/// A verse on its own line: «sadr ... ajuz».
final RegExp _verseLine = RegExp(r'^(.+?) \.\.\. (.+)$');

/// The blocks of a commentary's text.
List<CommentaryBlock> commentaryBlocks(String text) {
  final blocks = <CommentaryBlock>[];
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    final verse = _verseLine.firstMatch(line);
    if (verse != null) {
      var sadr = verse.group(1)!.trim();
      String? meter;
      final tag = _meter.matchAsPrefix(sadr);
      if (tag != null) {
        meter = tag.group(0);
        sadr = sadr.substring(tag.end).trim();
      }
      blocks.add(CommentaryVerse(sadr, verse.group(2)!.trim(), meter: meter));
      continue;
    }
    blocks.add(CommentaryProse(commentarySpans(line)));
  }
  return blocks;
}

/// The spans of a line of prose: the Qur'an («{...}», shown as «﴿...﴾»),
/// references and meter tags apart from the commentator's words.
List<CommentarySpan> commentarySpans(String line) {
  final found = <(int, int, SpanKind, String)>[];
  for (final m in _quran.allMatches(line)) {
    found.add((m.start, m.end, SpanKind.quran, '﴿${m.group(1)!.trim()}﴾'));
  }
  for (final m in _reference.allMatches(line)) {
    found.add((m.start, m.end, SpanKind.reference, m.group(0)!));
  }
  for (final m in _meter.allMatches(line)) {
    found.add((m.start, m.end, SpanKind.meter, m.group(0)!));
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  final spans = <CommentarySpan>[];
  var at = 0;
  for (final (start, end, kind, text) in found) {
    if (start < at) continue;
    if (start > at) {
      spans.add(CommentarySpan(SpanKind.text, line.substring(at, start)));
    }
    spans.add(CommentarySpan(kind, text));
    at = end;
  }
  if (at < line.length) {
    spans.add(CommentarySpan(SpanKind.text, line.substring(at)));
  }
  return spans;
}

/// A commentary, set for reading.
class CommentaryText extends StatelessWidget {
  const CommentaryText(this.text, {super.key});

  final String text;

  static Key verseKey(int n) => Key('commentary-verse-$n');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final prose = typography.commentary.colored(palette.text);
    final small = typography.note.colored(palette.text2);
    final blocks = commentaryBlocks(text);
    var verses = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (n, block) in blocks.indexed)
          Padding(
            padding: EdgeInsets.only(top: n == 0 ? 0 : AppSpacing.x8),
            child: switch (block) {
              CommentaryProse(:final spans) => Text.rich(
                TextSpan(
                  children: [
                    for (final span in spans)
                      TextSpan(
                        text: span.text,
                        style: switch (span.kind) {
                          SpanKind.text => null,
                          SpanKind.quran => typography.quran.colored(
                            palette.text,
                          ),
                          SpanKind.reference || SpanKind.meter => small,
                        },
                      ),
                  ],
                ),
                style: prose,
              ),
              CommentaryVerse(:final sadr, :final ajuz, :final meter) =>
                Padding(
                  key: verseKey(verses++),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (meter != null) Text(meter, style: small),
                      VerseHalves(
                        sadr: sadr,
                        ajuz: ajuz,
                        style: typography.verseQuote.colored(palette.text),
                      ),
                    ],
                  ),
                ),
            },
          ),
      ],
    );
  }
}
