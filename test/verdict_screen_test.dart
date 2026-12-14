// The verdicts on a verse whose words are all marked and that does not
// scan: an error in its marks (a few words marked otherwise and it scans),
// an error in its words (near a meter: where it leaves it), or no meter at
// all.
import 'dart:async';

import 'package:arood_engine/arood_engine.dart' show MismatchKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/prosody_words.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_models.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_widgets.dart';
import 'package:mizan_alarood/features/analyzer/result/suggestion_view.dart';
import 'package:mizan_alarood/features/analyzer/result/undiacritized_view.dart';
import 'package:mizan_alarood/features/analyzer/result/verdict_views.dart';
import 'package:mizan_alarood/features/analyzer/suggest/repair.dart';
import 'package:mizan_alarood/features/history/history.dart';
import 'package:mizan_alarood/features/meters/meters_screen.dart';

import 'helpers.dart';

const _light = AppPalette.light;

/// An analyzer whose repairs come when the test says so.
class HeldRepairs extends InPlaceAnalyzer {
  HeldRepairs() : super(diacritizer: KnownMarks.standard());

  final Completer<void> release = Completer<void>();

  @override
  Future<RepairView> repair(
    String sadr,
    String ajuz, {
    bool half = false,
  }) async {
    await release.future;
    return super.repair(sadr, ajuz, half: half);
  }
}

/// An app whose diacritizer knows the marks of the verses of these tests.
Future<void> start(WidgetTester tester, {InPlaceAnalyzer? analyzer}) async {
  setScreen(tester, const Size(412, 915));
  await pumpApp(
    tester,
    analyzer: analyzer ?? InPlaceAnalyzer(diacritizer: KnownMarks.standard()),
  );
}

/// The words of the marked verse card: which stand in amber, which on the
/// tint.
List<({String text, bool amber, bool tinted})> markedWords(
  WidgetTester tester,
) => [
  for (final word in tester.widgetList<VerseWord>(
    find.descendant(
      of: find.byType(MarkedVerseCard),
      matching: find.byType(VerseWord),
    ),
  ))
    (text: word.word, amber: word.missing, tinted: word.highlighted),
];

void main() {
  group('an error in the marks', () {
    testWidgets('the words at fault in amber, and the meter it is near', (
      tester,
    ) async {
      await start(tester);
      await analyze(tester, markErrorSadr, qifaAjuz);

      expect(find.byType(MarkErrorView), findsOneWidget);
      expect(find.byType(ResultView), findsNothing);
      final status = find.byKey(MarkErrorView.status);
      final label = tester.widget<Text>(
        find.descendant(of: status, matching: find.byType(Text)),
      );
      expect(label.data, 'الوزن مختلّ في التشكيل');
      expect(label.style!.color, _light.warn);
      expect(
        tester
            .widget<Icon>(
              find.descendant(of: status, matching: find.byType(Icon)),
            )
            .color,
        _light.warn,
      );
      final title = tester.widget<Text>(find.text('قريب من البحر الطويل'));
      expect(title.style!.fontSize, 26);
      expect(
        find.text('يستقيم الوزن إذا عدّلت حركات كلمة واحدة:'),
        findsOneWidget,
      );

      // The verse as typed, the one word in amber.
      final words = markedWords(tester);
      expect(words.map((w) => w.text).join(' '), '$markErrorSadr $qifaAjuz');
      expect(words.where((w) => w.amber).map((w) => w.text), ['نَبَكِ']);
      expect(words.where((w) => w.tinted), isEmpty);
      final amber = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byKey(MarkedVerseCard.wordKey(0, 1)),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect((amber.decoration! as BoxDecoration).color, _light.warnTint);

      // One action, and no meter claimed as found.
      expect(find.byKey(MarkErrorView.repairButton), findsOneWidget);
      expect(find.text('صحّح التشكيل تلقائياً'), findsOneWidget);
      expect(find.byKey(MarkErrorView.adoptButton), findsNothing);
      expect(find.byKey(MarkErrorView.undoButton), findsNothing);
      expect(find.text(Strings.soundVerse), findsNothing);
      expect(find.text(Strings.brokenVerse), findsNothing);
    });

    testWidgets('«صحّح التشكيل تلقائياً»: the corrected verse, its changed '
        'word tinted; «تراجع» goes back', (tester) async {
      await start(tester);
      await analyze(tester, markErrorSadr, qifaAjuz);
      await tester.tap(find.byKey(MarkErrorView.repairButton));
      await tester.pumpAndSettle();

      // What was done, in the primary colour, with a check.
      final status = find.byKey(MarkErrorView.status);
      final label = tester.widget<Text>(
        find.descendant(of: status, matching: find.byType(Text)),
      );
      expect(label.data, 'صحّحنا التشكيل');
      expect(label.style!.color, _light.primary);
      final icon = tester.widget<Icon>(
        find.descendant(of: status, matching: find.byType(Icon)),
      );
      expect(icon.icon, Icons.check_circle_outline_outlined);
      expect(icon.color, _light.primary);
      expect(find.text('يستقيم على البحر الطويل'), findsOneWidget);
      expect(find.text('عدّلنا حركات كلمة واحدة:'), findsOneWidget);
      expect(find.text(Strings.markError), findsNothing);
      expect(find.textContaining(Strings.repairLead), findsNothing);
      expect(find.text(Strings.suggestionCaption), findsOneWidget);

      var words = markedWords(tester);
      expect(words.where((w) => w.tinted).map((w) => w.text), ['نَبْكِ']);
      expect(words.where((w) => w.amber), isEmpty);
      // Nothing but that word is touched.
      expect(
        [
          for (final w in words)
            if (!w.tinted) w.text,
        ],
        [
          for (final w in '$markErrorSadr $qifaAjuz'.split(' '))
            if (w != 'نَبَكِ') w,
        ],
      );
      expect(find.text('اعتمد التصحيح'), findsOneWidget);
      expect(find.text('تراجع'), findsOneWidget);
      expect(find.byKey(MarkErrorView.repairButton), findsNothing);

      await tester.tap(find.byKey(MarkErrorView.undoButton));
      await tester.pumpAndSettle();
      words = markedWords(tester);
      expect(words.where((w) => w.amber).map((w) => w.text), ['نَبَكِ']);
      expect(find.byKey(MarkErrorView.repairButton), findsOneWidget);
      expect(find.text('الوزن مختلّ في التشكيل'), findsOneWidget);
      expect(find.text('قريب من البحر الطويل'), findsOneWidget);
    });

    testWidgets('«اعتمد التصحيح»: the corrected verse in the fields, '
        'analyzed and sound', (tester) async {
      await start(tester);
      await analyze(tester, markErrorSadr, qifaAjuz);
      await tester.tap(find.byKey(MarkErrorView.repairButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MarkErrorView.adoptButton));
      await tester.pumpAndSettle();

      expect(find.byType(MarkErrorView), findsNothing);
      expect(find.byType(ResultView), findsOneWidget);
      expect(find.text('البحر الطويل'), findsOneWidget);
      expect(find.text(Strings.soundVerse), findsOneWidget);
      expect(find.byType(MissingBanner), findsNothing);
      // The verse as typed is in the history as broken, the corrected one
      // as sound.
      final history = containerOf(tester).read(historyProvider);
      expect(history.map((e) => (e.sadr, e.fits)), [
        (qifaSadr, true),
        (markErrorSadr, false),
      ]);

      await goBack(tester);
      expect(
        tester
            .widget<TextField>(find.byKey(InputScreen.sadrField))
            .controller!
            .text,
        qifaSadr,
      );
    });

    testWidgets('two words: «كلمتين», both in amber', (tester) async {
      await start(tester);
      await analyze(tester, markErrorSadr, markErrorAjuz);
      expect(find.text('يستقيم الوزن إذا عدّلت حركات كلمتين:'), findsOneWidget);
      expect(markedWords(tester).where((w) => w.amber).map((w) => w.text), [
        'نَبَكِ',
        'بَيَنَ',
      ]);
    });

    testWidgets('a repair the model is not sure of: the other explanation '
        'under it, quietly; not in the preview', (tester) async {
      await start(tester);
      await analyze(tester, shuaraaVerse.sadr, shuaraaVerse.ajuz);

      expect(find.byType(MarkErrorView), findsOneWidget);
      expect(find.text('قريب من البحر الكامل'), findsOneWidget);
      expect(markedWords(tester).where((w) => w.amber).map((w) => w.text), [
        'الشُّعَرَءُ',
      ]);
      final card = find.byKey(MarkErrorView.alternative);
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.text('أو، إن كان تشكيلك صحيحاً:'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text('ينقصه حرف ساكن في «الشُّعَرَءُ».'),
        ),
        findsOneWidget,
      );
      // On the second surface, in no colour of its own.
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: card, matching: find.byType(DecoratedBox)).first,
      );
      expect((box.decoration as BoxDecoration).color, _light.surface2);
      for (final text in tester.widgetList<Text>(
        find.descendant(of: card, matching: find.byType(Text)),
      )) {
        expect(text.style!.color, anyOf(_light.text, _light.text2));
      }
      // Under the verse.
      expect(
        tester.getRect(card).top,
        greaterThan(tester.getRect(find.byType(MarkedVerseCard)).bottom),
      );

      // Not in the preview; back with «تراجع».
      await tester.tap(find.byKey(MarkErrorView.repairButton));
      await tester.pumpAndSettle();
      expect(find.byKey(MarkErrorView.alternative), findsNothing);
      await tester.tap(find.byKey(MarkErrorView.undoButton));
      await tester.pumpAndSettle();
      expect(find.byKey(MarkErrorView.alternative), findsOneWidget);
    });

    testWidgets('a repair the model is sure of: no other explanation', (
      tester,
    ) async {
      await start(tester);
      await analyze(tester, ghadarVerse.sadr, ghadarVerse.ajuz);
      expect(find.byType(MarkErrorView), findsOneWidget);
      expect(markedWords(tester).where((w) => w.amber).map((w) => w.text), [
        'غَادْرَ',
      ]);
      expect(find.byKey(MarkErrorView.alternative), findsNothing);
      expect(find.text(Strings.ifMarksRight), findsNothing);

      await goBack(tester);
      await analyze(tester, markErrorSadr, qifaAjuz);
      expect(find.byType(MarkErrorView), findsOneWidget);
      expect(find.byKey(MarkErrorView.alternative), findsNothing);
    });

    test('the other explanation is given only for the meter of the repair, '
        'and only when the repair is not sure', () {
      const mismatch = MismatchView(
        halfIndex: 0,
        halfTitle: 'الصدر',
        word: 'نَبَكِ',
        footName: 'مفاعيلن',
        expectedSymbols: '',
        actualSymbols: '',
        kind: '',
        plain: 'فيه متحرك في موضع ساكن في «نَبَكِ».',
      );
      BreakView viewOf(String meter, {bool far = false}) => BreakView(
        meter: meter,
        form: 'تام',
        halfCount: 2,
        mismatches: const [mismatch],
        isFar: far,
      );
      RepairView repairIn(String meter, {required bool confident}) =>
          RepairView(
            meter: meter,
            form: 'تام',
            sadr: qifaSadr,
            ajuz: qifaAjuz,
            sadrWords: const [1],
            ajuzWords: const [],
            confident: confident,
          );
      expect(
        MarkErrorView.alternativeOf(
          viewOf('الطويل'),
          repairIn('الطويل', confident: false),
        ),
        mismatch.plain,
      );
      expect(
        MarkErrorView.alternativeOf(
          viewOf('الطويل'),
          repairIn('الطويل', confident: true),
        ),
        isNull,
      );
      expect(
        MarkErrorView.alternativeOf(
          viewOf('البسيط'),
          repairIn('الطويل', confident: false),
        ),
        isNull,
      );
      expect(
        MarkErrorView.alternativeOf(
          viewOf('الطويل', far: true),
          repairIn('الطويل', confident: false),
        ),
        isNull,
      );
    });

    test('the count of words, in Arabic', () {
      expect(wordsToRepair(1), 'كلمة واحدة');
      expect(wordsToRepair(2), 'كلمتين');
      expect(wordsToRepair(3), '٣ كلمات');
      expect(wordsToRepair(10), '١٠ كلمات');
      expect(wordsToRepair(11), '١١ كلمة');
    });

    testWidgets('while the repair is looked for: progress', (tester) async {
      final analyzer = HeldRepairs();
      await start(tester, analyzer: analyzer);
      await tester.enterText(find.byKey(InputScreen.sadrField), markErrorSadr);
      await tester.enterText(find.byKey(InputScreen.ajuzField), qifaAjuz);
      await tester.tap(find.byKey(InputScreen.analyzeButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(MarkErrorView), findsNothing);
      expect(find.byType(ResultView), findsNothing);

      analyzer.release.complete();
      await tester.pumpAndSettle();
      expect(find.byType(MarkErrorView), findsOneWidget);
    });

    testWidgets('with no model the verse is shown as broken, as before', (
      tester,
    ) async {
      await start(tester, analyzer: InPlaceAnalyzer());
      await analyze(tester, markErrorSadr, qifaAjuz);
      expect(find.byType(MarkErrorView), findsNothing);
      expect(find.byType(ResultView), findsOneWidget);
      expect(find.text(Strings.brokenVerse), findsOneWidget);
    });
  });

  group('an error in the words', () {
    testWidgets('the broken-verse screen, with what is wrong and where in '
        'one sentence', (tester) async {
      await start(tester);
      // A word is missing: no marks make up for it.
      await analyze(tester, wordErrorSadr, qifaAjuz);

      expect(find.byType(MarkErrorView), findsNothing);
      expect(find.byType(UnmeteredView), findsNothing);
      expect(find.byType(ResultView), findsOneWidget);
      expect(find.text('في البيت كسر'), findsOneWidget);
      expect(find.text('قريب من البحر الطويل'), findsOneWidget);
      expect(find.byType(BreakCard), findsOneWidget);
      final sentence = tester.widget<Text>(
        find.textContaining('ينقصه حرف متحرك في «'),
      );
      expect(sentence.style!.color, _light.text2);
      // No button offers to correct it.
      expect(find.text(Strings.repairMarks), findsNothing);
    });

    test('each kind of break has its sentence', () {
      expect(
        breakSentence(MismatchKind.missingMoving, 'حَبِيبٍ'),
        'ينقصه حرف متحرك في «حَبِيبٍ».',
      );
      expect(
        breakSentence(MismatchKind.missingSakin, 'قِفَا'),
        'ينقصه حرف ساكن في «قِفَا».',
      );
      expect(
        breakSentence(MismatchKind.extraMoving, 'مَنْزِلِنَا'),
        'فيه حرف متحرك زائد في «مَنْزِلِنَا».',
      );
      expect(
        breakSentence(MismatchKind.extraSakin, 'مِنْهْ'),
        'فيه ساكن زائد في «مِنْهْ».',
      );
      expect(
        breakSentence(MismatchKind.sakinForMoving, 'نَبْكْ'),
        'فيه ساكن في موضع متحرك في «نَبْكْ».',
      );
      expect(
        breakSentence(MismatchKind.movingForSakin, 'نَبَكِ'),
        'فيه متحرك في موضع ساكن في «نَبَكِ».',
      );
      expect(breakSentence(MismatchKind.extraSakin, ''), 'فيه ساكن زائد.');
    });

    testWidgets('each kind is said on the screen', (tester) async {
      for (final (sadr, sentence) in breakExamples) {
        await start(tester, analyzer: InPlaceAnalyzer());
        await analyze(tester, sadr, qifaAjuz);
        expect(find.byType(ResultView), findsOneWidget, reason: sadr);
        expect(find.textContaining(sentence), findsOneWidget, reason: sadr);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('no meter at all', () {
    testWidgets('«البيت غير موزون», no meter named, and the way to the '
        'meters', (tester) async {
      await start(tester);
      await analyze(tester, proseVerse.sadr, proseVerse.ajuz);

      expect(find.byType(UnmeteredView), findsOneWidget);
      expect(find.byType(ResultView), findsNothing);
      expect(find.byType(MarkErrorView), findsNothing);
      final status = find.byKey(UnmeteredView.status);
      final label = tester.widget<Text>(
        find.descendant(of: status, matching: find.byType(Text)),
      );
      expect(label.data, 'البيت غير موزون');
      expect(label.style!.color, _light.danger);
      expect(
        find.text('لا يقترب من أي بحر من البحور الستة عشر.'),
        findsOneWidget,
      );
      // No meter at all: not the nearest, not a guess.
      expect(find.textContaining(Strings.nearestMeter), findsNothing);
      expect(find.textContaining(Strings.meterPrefix), findsNothing);
      expect(find.byType(BreakCard), findsNothing);
      // The verse itself is there, as typed.
      expect(
        markedWords(tester).map((w) => w.text).join(' '),
        '${proseVerse.sadr} ${proseVerse.ajuz}',
      );
      expect(markedWords(tester).where((w) => w.amber || w.tinted), isEmpty);

      await tester.tap(find.byKey(UnmeteredView.metersLink));
      await tester.pumpAndSettle();
      expect(find.byType(MetersScreen), findsOneWidget);
    });

    testWidgets('it is in the history as broken', (tester) async {
      await start(tester);
      await analyze(tester, proseVerse.sadr, proseVerse.ajuz);
      final entry = containerOf(tester).read(historyProvider).single;
      expect(entry.fits, isFalse);
      expect(entry.headline, AnalysisView.brokenHeadline);
    });

    testWidgets('a verse typed without marks is never given it: it keeps '
        'the suggestion flow', (tester) async {
      await start(
        tester,
        analyzer: InPlaceAnalyzer(diacritizer: FixtureDiacritizer()),
      );
      await analyze(tester, noMeterVerse.sadr, noMeterVerse.ajuz);
      expect(find.byType(UnmeteredView), findsNothing);
      expect(find.byType(UndiacritizedView), findsOneWidget);
      expect(find.byKey(UndiacritizedView.noMeterLine), findsOneWidget);
      expect(find.text(Strings.unmetered), findsNothing);
      expect(find.byType(SuggestedTashkeelView), findsNothing);
    });
  });
}
