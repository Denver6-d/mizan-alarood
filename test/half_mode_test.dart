// «شطر واحد»: one half weighed on its own, from the input to each kind of
// result, the history and the drafts that come back to the input.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/widgets/segmented_control.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/input/verse_draft.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_widgets.dart';
import 'package:mizan_alarood/features/analyzer/result/suggestion_view.dart';
import 'package:mizan_alarood/features/analyzer/result/verdict_views.dart';
import 'package:mizan_alarood/features/analyzer/verse_text.dart';
import 'package:mizan_alarood/features/history/history.dart';
import 'package:mizan_alarood/features/history/history_section.dart';

import 'helpers.dart';

String fieldText(WidgetTester tester, Key key) =>
    tester.widget<TextField>(find.byKey(key)).controller!.text;

/// The text of the status line of a result.
String statusOf(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(StatusLine.text)).data!;

/// The title of the result's heading.
String titleOf(WidgetTester tester) => tester
    .widget<Text>(
      find
          .descendant(
            of: find.byType(MeterHeading),
            matching: find.byType(Text),
          )
          .first,
    )
    .data!;

void main() {
  group('the mode', () {
    testWidgets('a verse by default; «شطر واحد» shows one field, named '
        'الشطر, with what it is for', (tester) async {
      await pumpApp(tester);
      final control = tester.widget<SegmentedControl<InputMode>>(
        find.byKey(InputScreen.modeControl),
      );
      expect(control.selected, InputMode.verse);
      expect(control.segments, [
        (InputMode.verse, Strings.verseMode),
        (InputMode.half, Strings.halfMode),
      ]);
      // Above the fields.
      expect(
        tester.getTopLeft(find.byKey(InputScreen.modeControl)).dy,
        lessThan(tester.getTopLeft(find.byKey(InputScreen.verseCard)).dy),
      );
      expect(find.byKey(InputScreen.sadrField), findsOneWidget);
      expect(find.byKey(InputScreen.halfField), findsNothing);
      expect(find.text(Strings.analyze), findsOneWidget);

      await tester.tap(find.byKey(InputScreen.modeSegment(InputMode.half)));
      await tester.pumpAndSettle();
      expect(find.byKey(InputScreen.sadrField), findsNothing);
      expect(find.byKey(InputScreen.ajuzField), findsNothing);
      expect(find.byKey(InputScreen.halfField), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(InputScreen.halfLabel)).data,
        Strings.half,
      );
      final field = tester.widget<TextField>(find.byKey(InputScreen.halfField));
      expect(field.decoration!.hintText, Strings.halfHint);
      expect(
        Strings.halfHint,
        'لتجربة شطر أثناء النظم، أو لأبيات المشطور والمنهوك.',
      );
      expect(find.text(Strings.analyzeHalf), findsOneWidget);
    });

    testWidgets('each mode keeps its own text', (tester) async {
      await pumpApp(tester);
      await tester.enterText(find.byKey(InputScreen.sadrField), qifaSadr);
      await tester.enterText(find.byKey(InputScreen.ajuzField), qifaAjuz);
      await tester.tap(find.byKey(InputScreen.modeSegment(InputMode.half)));
      await tester.pumpAndSettle();
      expect(fieldText(tester, InputScreen.halfField), isEmpty);
      await tester.enterText(find.byKey(InputScreen.halfField), halfLine);
      await tester.tap(find.byKey(InputScreen.modeSegment(InputMode.verse)));
      await tester.pumpAndSettle();
      expect(fieldText(tester, InputScreen.sadrField), qifaSadr);
      expect(fieldText(tester, InputScreen.ajuzField), qifaAjuz);
      await tester.tap(find.byKey(InputScreen.modeSegment(InputMode.half)));
      await tester.pumpAndSettle();
      expect(fieldText(tester, InputScreen.halfField), halfLine);
    });

    testWidgets('an empty half is named, and takes the focus', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.modeSegment(InputMode.half)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(InputScreen.analyzeButton));
      await tester.pumpAndSettle();
      expect(find.byType(ResultScreen), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(InputScreen.missingHalfCaption)).data,
        Strings.halfMissing,
      );
      final field = tester.widget<TextField>(find.byKey(InputScreen.halfField));
      expect(field.focusNode!.hasFocus, isTrue);
    });

    testWidgets('a verse from the library goes back to «بيت كامل»', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.modeSegment(InputMode.half)));
      await tester.pumpAndSettle();
      containerOf(tester)
          .read(verseDraftProvider.notifier)
          .show(
            const VerseDraft(
              verse: VerseText(qifaSadr, qifaAjuz),
              half: 0,
              cursor: 0,
              focus: false,
            ),
          );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SegmentedControl<InputMode>>(
              find.byKey(InputScreen.modeControl),
            )
            .selected,
        InputMode.verse,
      );
      expect(fieldText(tester, InputScreen.sadrField), qifaSadr);
      expect(fieldText(tester, InputScreen.ajuzField), qifaAjuz);
    });
  });

  group('the results of a half', () {
    testWidgets('sound, either half: «شطر من البحر الطويل», one row of '
        'scansion, no قافية', (tester) async {
      await pumpApp(tester);
      await weighHalf(tester, halfEither);
      expect(find.byType(ResultView), findsOneWidget);
      expect(statusOf(tester), Strings.soundHalf);
      expect(statusOf(tester), 'شطر سليم الوزن');
      expect(titleOf(tester), 'شطر من البحر الطويل');
      expect(find.byType(FeetSection), findsOneWidget);
      expect(
        find.text('${Strings.scansionOf} ${Strings.half}'),
        findsOneWidget,
      );
      expect(find.byType(QafiyaCard), findsNothing);
      expect(find.text('تام${Strings.dot}آخره مفاعلن (قبض)'), findsOneWidget);
    });

    testWidgets('only a second half: «عجز من البحر البسيط»', (tester) async {
      await pumpApp(tester);
      await weighHalf(tester, halfAjuzOnly);
      expect(titleOf(tester), 'عجز من البحر البسيط');
    });

    testWidgets('only a first half: «صدر من البحر المنسرح»', (tester) async {
      await pumpApp(tester);
      await weighHalf(tester, halfSadrOnly);
      expect(titleOf(tester), 'صدر من البحر المنسرح');
    });

    testWidgets('a line of مشطور الرجز: its form, its قافية, and the meters '
        'it can be a half of', (tester) async {
      await pumpApp(tester);
      await weighHalf(tester, halfLine);
      expect(statusOf(tester), Strings.soundHalf);
      expect(titleOf(tester), 'مشطور الرجز');
      expect(find.byType(QafiyaCard), findsOneWidget);
      expect(find.byType(FeetSection), findsOneWidget);
      expect(
        find.textContaining('${Strings.alsoHalfOf}: الرجز تام'),
        findsOneWidget,
      );
    });

    testWidgets('an error in the marks: the words, and the repair', (
      tester,
    ) async {
      await pumpApp(
        tester,
        analyzer: InPlaceAnalyzer(diacritizer: halfMarks()),
      );
      await weighHalf(tester, markErrorSadr);
      expect(find.byType(MarkErrorView), findsOneWidget);
      // One half, one line of words.
      final card = tester.widget<MarkedVerseCard>(find.byType(MarkedVerseCard));
      expect(card.halves, hasLength(1));
      expect(card.halves.single.$1, markErrorSadr);
      expect(card.halves.single.$2, [1]);
      await tester.tap(find.byKey(MarkErrorView.repairButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MarkErrorView.adoptButton));
      await tester.pumpAndSettle();
      // Adopted: weighed again as a half, and sound.
      expect(statusOf(tester), Strings.soundHalf);
      expect(titleOf(tester), 'شطر من البحر الطويل');
    });

    testWidgets('an error in the words: where the half leaves its meter', (
      tester,
    ) async {
      // No model: no repair of the marks to offer.
      await pumpApp(tester);
      await weighHalf(tester, brokenSadr);
      expect(statusOf(tester), Strings.brokenHalf);
      expect(titleOf(tester), '${Strings.nearestMeter} الطويل');
      expect(find.byType(BreakCard), findsOneWidget);
      // The status has said the half is broken; the plain sentence follows.
      expect(find.text(Strings.lineBroken), findsNothing);
      expect(find.textContaining('حَبِبٍ'), findsWidgets);
      // One meter nearest: no other is named.
      expect(find.textContaining(Strings.mayAlsoBe), findsNothing);
    });

    testWidgets('an error in the words, as near to several meters: the first '
        'is named, the others in one line', (tester) async {
      await pumpApp(tester);
      await weighHalf(tester, tiedHalf);
      expect(statusOf(tester), Strings.brokenHalf);
      expect(titleOf(tester), '${Strings.nearestMeter} الطويل');
      expect(find.text('${Strings.mayAlsoBe}: الكامل، الرجز'), findsOneWidget);
      expect(find.byType(BreakCard), findsOneWidget);
      // The break is where the half leaves the meter named.
      expect(find.textContaining('تُوِّدِ'), findsWidgets);
    });

    testWidgets('as near to more than four meters: three are named after '
        'the first, then «وغيرها»', (tester) async {
      await pumpApp(tester);
      await weighHalf(tester, manyTiedHalf);
      expect(titleOf(tester), '${Strings.nearestMeter} الطويل');
      expect(
        find.text('${Strings.mayAlsoBe}: الكامل، البسيط، الخفيف وغيرها'),
        findsOneWidget,
      );
    });

    testWidgets('near no meter: «الشطر غير موزون»', (tester) async {
      await pumpApp(
        tester,
        analyzer: InPlaceAnalyzer(diacritizer: halfMarks()),
      );
      await weighHalf(tester, halfProse);
      expect(find.byType(UnmeteredView), findsOneWidget);
      expect(find.text(Strings.unmeteredHalf), findsOneWidget);
    });

    testWidgets('typed without its marks: a reading is suggested, and '
        'adopted as a half', (tester) async {
      final analyzer = InPlaceAnalyzer(diacritizer: halfMarks());
      await pumpApp(tester, analyzer: analyzer);
      await weighHalf(tester, 'قفا نبك من ذكرى حبيب ومنزل');
      expect(find.byType(SuggestedTashkeelView), findsOneWidget);
      expect(analyzer.suggested.single.isHalf, isTrue);
      await tester.tap(find.byKey(SuggestedTashkeelView.adoptButton));
      await tester.pumpAndSettle();
      expect(statusOf(tester), Strings.soundHalf);
      // Back at the input, the reading is in the field of the half.
      await goBack(tester);
      expect(
        tester
            .widget<SegmentedControl<InputMode>>(
              find.byKey(InputScreen.modeControl),
            )
            .selected,
        InputMode.half,
      );
      expect(fieldText(tester, InputScreen.halfField), startsWith('قِفَا'));
    });
  });

  group('the history', () {
    testWidgets('a half is kept as one, and reopens as one', (tester) async {
      await pumpApp(tester);
      await weighHalf(tester, halfLine);
      final entry = containerOf(tester).read(historyProvider).first;
      expect(entry.isHalf, isTrue);
      expect(entry.ajuz, isEmpty);
      expect(entry.headline, 'مشطور الرجز');
      expect(entry.meter, 'الرجز');
      await goBack(tester);
      final row = find.byKey(HistorySection.rowKey(entry));
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(statusOf(tester), Strings.soundHalf);
      expect(titleOf(tester), 'مشطور الرجز');
    });

    test('the mode and the meter are stored; entries of before have '
        'neither', () {
      const entry = HistoryEntry(
        sadr: qifaSadr,
        ajuz: '',
        headline: 'شطر · الطويل',
        fits: true,
        meter: 'الطويل',
        isHalf: true,
      );
      final json = jsonDecode(jsonEncode(entry.toJson()));
      expect(json['mode'], 'half');
      expect(HistoryEntry.fromJson(json), entry);
      expect(HistoryEntry.fromJson(json)!.shownIn, 'الطويل');
      final old = HistoryEntry.fromJson({
        'sadr': qifaSadr,
        'ajuz': qifaAjuz,
        'headline': 'الطويل',
        'fits': true,
      })!;
      expect(old.isHalf, isFalse);
      expect(old.shownIn, 'الطويل');
      // A verse and the same text as a half are two entries.
      expect(
        entry.isSameVerse(
          const HistoryEntry(
            sadr: qifaSadr,
            ajuz: '',
            headline: 'x',
            fits: true,
          ),
        ),
        isFalse,
      );
    });

    testWidgets('an entry stored before the mode was kept opens as a verse', (
      tester,
    ) async {
      await pumpApp(
        tester,
        stored: {
          PreferenceKeys.history: jsonEncode([
            const HistoryEntry(
              sadr: qifaSadr,
              ajuz: qifaAjuz,
              headline: 'الطويل',
              fits: true,
            ).toJson(),
          ]),
        },
      );
      final row = find.byKey(
        HistorySection.rowKey(
          const HistoryEntry(
            sadr: qifaSadr,
            ajuz: qifaAjuz,
            headline: 'الطويل',
            fits: true,
          ),
        ),
      );
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(statusOf(tester), Strings.soundVerse);
    });
  });
}
