// A commentary as it is read: prose as it is, quoted verses as verses, the
// Qur'an in its brackets, references and meter tags small.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/features/library/ui/commentary_text.dart';
import 'package:mizan_alarood/features/library/ui/library_widgets.dart';

/// Al-Zuzani on «قفا نبك», shortened: prose, a Qur'an quotation with its
/// reference, a meter tag and a verse he quotes.
const String _commentary =
    'الكاشح: المضمر العداوة في كشحه، ومنه قوله عز وجل: '
    '{وعرضنا جهنم يومئذ للكافرين عرضا} [الكهف: 100] وهذا من النوادر.\n'
    'كما قال جرير [الكامل] :\n'
    'كذبتك عينك أم رأيت بواسط ... غلس الظلام من الرباب خيالا\n'
    'أي: أكذبتك عينك.';

/// Every span within [root], the nested ones too.
List<TextSpan> _spans(TextSpan root) {
  final out = <TextSpan>[];
  root.visitChildren((span) {
    if (span is TextSpan) out.add(span);
    return true;
  });
  return out;
}

void main() {
  group('the blocks of a commentary', () {
    test('prose, a quoted verse, prose', () {
      final blocks = commentaryBlocks(_commentary);
      expect(blocks.map((b) => b.runtimeType), [
        CommentaryProse,
        CommentaryProse,
        CommentaryVerse,
        CommentaryProse,
      ]);
      final verse = blocks[2] as CommentaryVerse;
      expect(verse.sadr, 'كذبتك عينك أم رأيت بواسط');
      expect(verse.ajuz, 'غلس الظلام من الرباب خيالا');
    });

    test('the Qur\'an in its brackets, its reference apart', () {
      final spans =
          (commentaryBlocks(_commentary).first as CommentaryProse).spans;
      expect(spans, [
        const CommentarySpan(
          SpanKind.text,
          'الكاشح: المضمر العداوة في كشحه، ومنه قوله عز وجل: ',
        ),
        const CommentarySpan(
          SpanKind.quran,
          '﴿وعرضنا جهنم يومئذ للكافرين عرضا﴾',
        ),
        const CommentarySpan(SpanKind.text, ' '),
        const CommentarySpan(SpanKind.reference, '[الكهف: 100]'),
        const CommentarySpan(SpanKind.text, ' وهذا من النوادر.'),
      ]);
    });

    test('a meter tag apart', () {
      final spans = (commentaryBlocks(_commentary)[1] as CommentaryProse).spans;
      expect(spans, [
        const CommentarySpan(SpanKind.text, 'كما قال جرير '),
        const CommentarySpan(SpanKind.meter, '[الكامل]'),
        const CommentarySpan(SpanKind.text, ' :'),
      ]);
    });

    test('a meter tag before a verse on its line stays with the verse', () {
      final verse =
          commentaryBlocks('[من الطويل] ألا أيها الليل ... بصبح وما').single
              as CommentaryVerse;
      expect(verse.meter, '[من الطويل]');
      expect(verse.sadr, 'ألا أيها الليل');
    });

    test('prose with none of them, and the commentator\'s own brackets', () {
      const text = 'يقول (بالعلياء) فجاء بالياء [وقيل غير ذلك]';
      expect((commentaryBlocks(text).single as CommentaryProse).spans, [
        const CommentarySpan(SpanKind.text, text),
      ]);
    });

    test('a range of verses, and Arabic digits', () {
      final spans =
          (commentaryBlocks('{الله يستهزئ بهم} [البقرة: ١٤ - ١٥]').single
                  as CommentaryProse)
              .spans;
      expect(spans.map((s) => s.kind), [
        SpanKind.quran,
        SpanKind.text,
        SpanKind.reference,
      ]);
    });
  });

  testWidgets('set for reading: the verse in Amiri, stacked and a step '
      'smaller; the Qur\'an in Amiri; tags small in text2', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SizedBox(width: 380, child: CommentaryText(_commentary)),
          ),
        ),
      ),
    );
    final context = tester.element(find.byType(CommentaryText));
    final typography = context.typography;
    final palette = context.palette;

    // The verse: its halves stacked, the first at the right, the second at
    // the left, in Amiri a step below the verse explained.
    final halves = tester.widget<VerseHalves>(
      find.descendant(
        of: find.byKey(CommentaryText.verseKey(0)),
        matching: find.byType(VerseHalves),
      ),
    );
    expect(halves.sideBySide, isFalse);
    expect(halves.style.fontFamily, typography.verseReader.fontFamily);
    expect(halves.style.fontSize, lessThan(typography.verseReader.fontSize!));
    final sadr = find.text('كذبتك عينك أم رأيت بواسط');
    final ajuz = find.text('غلس الظلام من الرباب خيالا');
    expect(tester.getRect(ajuz).top, greaterThan(tester.getRect(sadr).top));
    // In a right-to-left page: the first half from the right, the second
    // to the left.
    expect(tester.widget<Text>(sadr).textAlign, TextAlign.start);
    expect(tester.widget<Text>(ajuz).textAlign, TextAlign.end);

    // The spans of the first paragraph.
    final rich = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text as TextSpan)
        .firstWhere((s) => s.toPlainText().startsWith('الكاشح'));
    TextSpan span(String text) =>
        _spans(rich).firstWhere((s) => s.text == text);
    final quran = span('﴿وعرضنا جهنم يومئذ للكافرين عرضا﴾');
    expect(quran.style!.fontFamily, typography.verseReader.fontFamily);
    final reference = span('[الكهف: 100]');
    expect(reference.style!.fontSize, typography.note.fontSize);
    expect(reference.style!.color, palette.text2);
    // The prose as it is.
    expect(
      rich.toPlainText(),
      'الكاشح: المضمر العداوة في كشحه، ومنه قوله عز وجل: '
      '﴿وعرضنا جهنم يومئذ للكافرين عرضا﴾ [الكهف: 100] وهذا من النوادر.',
    );
    final meter = _spans(
      tester
          .widgetList<RichText>(find.byType(RichText))
          .map((r) => r.text as TextSpan)
          .firstWhere((s) => s.toPlainText().startsWith('كما قال')),
    ).firstWhere((s) => s.text == '[الكامل]');
    expect(meter.style!.color, palette.text2);
    expect(meter.style!.fontSize, typography.note.fontSize);
  });
}
