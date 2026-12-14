import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:arood_engine/arood_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/widgets/app_top_bar.dart';
import 'package:mizan_alarood/core/widgets/segmented_control.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_widgets.dart';
import 'package:mizan_alarood/features/analyzer/result/suggestion_view.dart';
import 'package:mizan_alarood/features/analyzer/result/undiacritized_view.dart';
import 'package:mizan_alarood/features/analyzer/suggest/suggestion.dart';
import 'package:mizan_alarood/features/history/history.dart';

import 'helpers.dart';

const _light = AppPalette.light;

/// What the reference chose for verse [n] of the engine's fixture.
Map<String, Object?> spikeOf(int n) {
  final fixture = jsonDecode(
    File('packages/arood_engine/test/fixtures/guided_set_a.json')
        .readAsStringSync(),
  ) as Map;
  return ((fixture['verses'] as List)[n] as Map)['spike']
      as Map<String, Object?>;
}

/// An analyzer whose suggestions come when the test says so.
class HeldSuggestions extends InPlaceAnalyzer {
  HeldSuggestions() : super(diacritizer: FixtureDiacritizer());

  final Completer<void> release = Completer<void>();

  @override
  Future<SuggestionView> suggest(
    String sadr,
    String ajuz, {
    bool half = false,
  }) async {
    await release.future;
    return super.suggest(sadr, ajuz, half: half);
  }
}

/// The text field of a half, as it stands.
String fieldText(WidgetTester tester, Key key) =>
    tester.widget<TextField>(find.byKey(key)).controller!.text;

/// The words of the shown verse: whether each stands on the tint, and the
/// letters of it that are underlined.
List<({String text, bool tinted, List<String> underlined})> wordsOf(
  WidgetTester tester,
) => [
  for (final word in tester.widgetList<VerseWord>(
    find.descendant(
      of: find.byType(SuggestedVerseCard),
      matching: find.byType(VerseWord),
    ),
  ))
    (
      text: word.word,
      tinted: word.highlighted,
      underlined: [
        for (final span in word.spans!.cast<TextSpan>())
          if (span.style?.decoration == TextDecoration.underline) span.text!,
      ],
    ),
];

/// An analyzer whose suggestion took the wider second search.
class WiderSearchAnalyzer extends InPlaceAnalyzer {
  WiderSearchAnalyzer() : super(diacritizer: FixtureDiacritizer());

  @override
  Future<SuggestionView> suggest(
    String sadr,
    String ajuz, {
    bool half = false,
  }) async {
    final s = await super.suggest(sadr, ajuz, half: half);
    return SuggestionView(
      SuggestionState.likely,
      s.readings.take(1).toList(),
      widerSearch: true,
    );
  }
}

Future<void> start(WidgetTester tester, {InPlaceAnalyzer? analyzer}) async {
  setScreen(tester, const Size(412, 915));
  await pumpApp(
    tester,
    analyzer: analyzer ?? InPlaceAnalyzer(diacritizer: FixtureDiacritizer()),
  );
}

void main() {
  testWidgets('certain: one reading, its meter, every word it marked on the '
      'tint', (tester) async {
    await start(tester);
    final verse = FixtureDiacritizer.verse(0);
    await analyze(tester, verse.sadr, verse.ajuz);

    expect(find.byType(SuggestedTashkeelView), findsOneWidget);
    expect(find.byType(UndiacritizedView), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AppTopBar),
        matching: find.text(Strings.suggestionTitle),
      ),
      findsOneWidget,
    );
    final status = find.byKey(SuggestedTashkeelView.status);
    final label = tester.widget<Text>(
      find.descendant(of: status, matching: find.byType(Text)),
    );
    expect(label.data, 'اقترحنا تشكيلاً يستقيم به الوزن');
    expect(label.style!.color, _light.primary);
    expect(
      tester
          .widget<Icon>(
            find.descendant(of: status, matching: find.byType(Icon)),
          )
          .icon,
      Icons.check_circle_outline_outlined,
    );
    final title = tester.widget<Text>(find.text('البحر الطويل'));
    expect(title.style!.fontSize, 26);
    expect(find.byType(SegmentedControl<int>), findsNothing);
    final caption = tester.widget<Text>(
      find.text('راجع التشكيل المقترح، فقد تخطئ بعض الحركات.'),
    );
    expect(caption.style!.color, _light.text2);
    expect(caption.style!.fontSize, 12);
    expect(find.text('اعتمد هذا التشكيل'), findsOneWidget);
    expect(find.text('سأشكّل بنفسي'), findsOneWidget);

    // Nothing was typed with its marks: every word stands on the tint,
    // one block a word, its corners rounded, all of one height.
    final words = wordsOf(tester);
    expect(words, isNotEmpty);
    expect(words.map((w) => w.tinted), everyElement(isTrue));
    expect(words.expand((w) => w.underlined), isEmpty);
    // What is shown is the reading, word for word.
    expect(
      TashkeelClass.split(words.map((w) => w.text).join(' ')).base,
      '${verse.sadr} ${verse.ajuz}',
    );
    final boxes = find.descendant(
      of: find.byType(SuggestedVerseCard),
      matching: find.byType(AnimatedContainer),
    );
    expect(boxes, findsNWidgets(words.length));
    for (final box in tester.widgetList<AnimatedContainer>(boxes)) {
      final decoration = box.decoration! as BoxDecoration;
      expect(decoration.color, _light.primaryTint);
      expect(
        decoration.borderRadius,
        const BorderRadius.all(Radius.circular(AppRadii.word)),
      );
    }
    final heights = {
      for (final box in tester.renderObjectList<RenderBox>(boxes))
        box.size.height,
    };
    expect(heights, hasLength(1));
    // The verse in the card is in Amiri, as in the other verse cards.
    final card = tester.widget<RichText>(
      find
          .descendant(
            of: find.byType(SuggestedVerseCard),
            matching: find.byType(RichText),
          )
          .first,
    );
    // Text.rich puts the verse's span under the default style.
    final verseStyle = (card.text as TextSpan).children!.first.style!;
    expect(verseStyle.fontFamily, AppFonts.verse);
    expect(verseStyle.fontSize, 21);
  });

  testWidgets('a word the user marked in full is not tinted; the others '
      'are', (tester) async {
    await start(tester);
    final verse = FixtureDiacritizer.verse(0);
    // The first word typed with its marks.
    const first = 'وَمَنْ';
    final typed = '$first${verse.sadr.substring(3)}';
    expect(TashkeelClass.split(typed).base, verse.sadr);
    await analyze(tester, typed, verse.ajuz);

    final words = wordsOf(tester);
    expect(words.first.text, first);
    expect(words.first.tinted, isFalse);
    expect(words.skip(1).map((w) => w.tinted), everyElement(isTrue));
    final box = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byKey(SuggestedVerseCard.wordKey(0, 0)),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect((box.decoration! as BoxDecoration).color, isNull);
  });

  testWidgets('a letter the suggestion wrote differently has a thin line '
      'under it, in the primary colour', (tester) async {
    await start(
      tester,
      analyzer: InPlaceAnalyzer(
        diacritizer: MarksDiacritizer(bareAlifMarks.sadr, bareAlifMarks.ajuz),
      ),
    );
    await analyze(tester, bareAlifVerse.sadr, bareAlifVerse.ajuz);
    expect(find.byType(SuggestedTashkeelView), findsOneWidget);

    final words = wordsOf(tester);
    final rewritten = words.where((w) => w.underlined.isNotEmpty).toList();
    expect(rewritten.single.text, 'أَصْبَحَتْ');
    expect(rewritten.single.underlined, ['أَ']);
    expect(rewritten.single.tinted, isTrue);
    final word = tester.widget<VerseWord>(
      find.widgetWithText(VerseWord, 'أَصْبَحَتْ', skipOffstage: false),
    );
    final style = word.spans!.cast<TextSpan>().first.style!;
    expect(style.decorationColor, _light.primary);
    expect(style.backgroundColor, isNull);
  });

  testWidgets('likely: the two meters, a switch between their readings', (
    tester,
  ) async {
    await start(tester);
    final verse = FixtureDiacritizer.verse(13);
    final top2 = (spikeOf(13)['top2']! as List).cast<String>();
    await analyze(tester, verse.sadr, verse.ajuz);

    final status = find.byKey(SuggestedTashkeelView.status);
    final label = tester.widget<Text>(
      find.descendant(of: status, matching: find.byType(Text)),
    );
    expect(label.data, 'الوزن مرجَّح لا مؤكَّد');
    expect(label.style!.color, _light.warn);
    expect(find.text('الأرجح: ${top2[0]}'), findsOneWidget);
    final also = tester.widget<Text>(find.text('ويحتمل: ${top2[1]}'));
    expect(also.style!.fontSize, 14);
    expect(also.style!.color, _light.text2);

    final control = tester.widget<SegmentedControl<int>>(
      find.byKey(SuggestedTashkeelView.readingSwitch),
    );
    expect(control.segments, [(0, top2[0]), (1, top2[1])]);
    expect(control.selected, 0);
    String shown() => wordsOf(tester).map((w) => w.text).join(' ');
    final firstReading = shown();

    await tester.tap(find.text(top2[1]));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SegmentedControl<int>>(
            find.byKey(SuggestedTashkeelView.readingSwitch),
          )
          .selected,
      1,
    );
    final secondReading = shown();
    expect(secondReading, isNot(firstReading));
    final (shownSadr, shownAjuz) = _halvesOf(tester);
    expect(
      analyzeVerse(shownSadr, shownAjuz).candidates.map((c) => c.meter.name),
      contains(top2[1]),
    );

    // The reading adopted is the one shown.
    await tester.tap(find.byKey(SuggestedTashkeelView.adoptButton));
    await tester.pumpAndSettle();
    expect(find.byType(ResultView), findsOneWidget);
    expect(find.text('البحر ${top2[1]}'), findsOneWidget);
  });

  testWidgets('a reading adopted for the second meter is shown in that '
      'meter, though its text scans in the first as well', (tester) async {
    await start(tester);
    // A verse of الرجز whose feet are all مُسْتَفْعِلُنْ: the same text
    // scans as الكامل, which the engine ranks second.
    final verse = FixtureDiacritizer.verse(20);
    await analyze(tester, verse.sadr, verse.ajuz);
    final control = tester.widget<SegmentedControl<int>>(
      find.byKey(SuggestedTashkeelView.readingSwitch),
    );
    expect(control.segments.map((s) => s.$2), ['الرجز', 'الكامل']);
    await tester.tap(find.text('الكامل'));
    await tester.pumpAndSettle();
    final card = tester.widget<SuggestedVerseCard>(
      find.byType(SuggestedVerseCard),
    );
    // Left to itself, the engine reads that text as الرجز.
    final reading = card.reading;
    expect(analyzeToView(reading.sadr, reading.ajuz).fit!.meter, 'الرجز');

    await tester.tap(find.byKey(SuggestedTashkeelView.adoptButton));
    await tester.pumpAndSettle();
    expect(find.byType(ResultView), findsOneWidget);
    expect(find.text('البحر الكامل'), findsOneWidget);
    expect(find.text('البحر الرجز'), findsNothing);
    // And it is in the history under the meter it was adopted in.
    final entry = containerOf(tester).read(historyProvider).single;
    expect(entry.headline, 'الكامل');

    // Opened again from the history, it is shown in that meter still.
    await goBack(tester);
    await tester.tap(find.text('الكامل').last);
    await tester.pumpAndSettle();
    expect(find.text('البحر الكامل'), findsOneWidget);
  });

  testWidgets('likely, one meter (the wider second search): never shown as '
      'certain, no switch, and its own caption', (tester) async {
    await start(tester, analyzer: WiderSearchAnalyzer());
    final verse = FixtureDiacritizer.verse(0);
    await analyze(tester, verse.sadr, verse.ajuz);

    expect(find.byType(SuggestedTashkeelView), findsOneWidget);
    final status = find.byKey(SuggestedTashkeelView.status);
    final label = tester.widget<Text>(
      find.descendant(of: status, matching: find.byType(Text)),
    );
    expect(label.data, Strings.suggestionLikely);
    expect(label.style!.color, _light.warn);
    expect(find.text('${Strings.mostLikely}: الطويل'), findsOneWidget);
    expect(find.textContaining(Strings.alsoPossible), findsNothing);
    expect(find.byKey(SuggestedTashkeelView.readingSwitch), findsNothing);
    expect(find.text(Strings.suggestionCertain), findsNothing);
    final caption = tester.widget<Text>(
      find.byKey(SuggestedTashkeelView.caption),
    );
    expect(
      caption.data,
      'وجدنا الوزن بعد بحث أوسع، والتشكيل المقترح أقل دقة، فراجعه كلمةً كلمة.',
    );
    expect(caption.style!.color, _light.text2);
    expect(find.text(Strings.suggestionCaption), findsNothing);

    // Adopted, it is analyzed like any verse.
    await tester.tap(find.byKey(SuggestedTashkeelView.adoptButton));
    await tester.pumpAndSettle();
    expect(find.byType(ResultView), findsOneWidget);
    expect(find.text('البحر الطويل'), findsOneWidget);
  });

  testWidgets('none: the verse to be marked by hand, and why', (tester) async {
    await start(tester);
    const verse = noMeterVerse;
    await analyze(tester, verse.sadr, verse.ajuz);

    expect(find.byType(SuggestedTashkeelView), findsNothing);
    expect(find.byType(UndiacritizedView), findsOneWidget);
    final line = tester.widget<Text>(find.byKey(UndiacritizedView.noMeterLine));
    expect(line.data, 'لم نجد وزناً يستقيم به البيت دون تشكيل.');
    expect(line.style!.color, _light.text2);
    expect(find.text(Strings.missingTitle), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppTopBar),
        matching: find.text(Strings.resultTitle),
      ),
      findsOneWidget,
    );
  });

  testWidgets('with no model, the screen of before: no line about the '
      'search', (tester) async {
    await start(tester, analyzer: InPlaceAnalyzer());
    final verse = FixtureDiacritizer.verse(0);
    await analyze(tester, verse.sadr, verse.ajuz);
    expect(find.byType(UndiacritizedView), findsOneWidget);
    expect(find.byKey(UndiacritizedView.noMeterLine), findsNothing);
  });

  testWidgets('a verse too long for the model: the screen of before, and the '
      'model is not asked', (tester) async {
    final diacritizer = FixtureDiacritizer();
    await start(tester, analyzer: InPlaceAnalyzer(diacritizer: diacritizer));
    final half = List.filled(40, 'قفا').join(' ');
    await analyze(tester, half, half);
    expect(find.byType(UndiacritizedView), findsOneWidget);
    expect(find.byKey(UndiacritizedView.noMeterLine), findsNothing);
    expect(diacritizer.calls, 0);
  });

  testWidgets('while the model works: progress, «نقترح تشكيلاً…»', (
    tester,
  ) async {
    final analyzer = HeldSuggestions();
    await start(tester, analyzer: analyzer);
    final verse = FixtureDiacritizer.verse(0);
    await tester.enterText(find.byKey(InputScreen.sadrField), verse.sadr);
    await tester.enterText(find.byKey(InputScreen.ajuzField), verse.ajuz);
    await tester.tap(find.byKey(InputScreen.analyzeButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('نقترح تشكيلاً…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(UndiacritizedView), findsNothing);

    analyzer.release.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SuggestedTashkeelView), findsOneWidget);
  });

  testWidgets('«اعتمد هذا التشكيل»: the reading in the fields, analyzed, and '
      'only then in the history', (tester) async {
    await start(tester);
    final verse = FixtureDiacritizer.verse(0);
    await analyze(tester, verse.sadr, verse.ajuz);
    expect(containerOf(tester).read(historyProvider), isEmpty);
    final halves = _halvesOf(tester);

    await tester.tap(find.byKey(SuggestedTashkeelView.adoptButton));
    await tester.pumpAndSettle();

    expect(find.byType(SuggestedTashkeelView), findsNothing);
    expect(find.byType(ResultView), findsOneWidget);
    expect(find.text('البحر الطويل'), findsOneWidget);
    expect(find.byType(StatusLine), findsOneWidget);
    // What was adopted is complete: no word of it lacks its tashkeel.
    expect(find.byType(MissingBanner), findsNothing);
    final history = containerOf(tester).read(historyProvider);
    expect(history.map((e) => (e.sadr, e.ajuz)), [(halves.$1, halves.$2)]);

    // Back: the input holds the adopted reading, the keyboard down.
    await goBack(tester);
    expect(find.byType(InputScreen), findsOneWidget);
    expect(fieldText(tester, InputScreen.sadrField), halves.$1);
    expect(fieldText(tester, InputScreen.ajuzField), halves.$2);
    expect(
      tester
          .widget<TextField>(find.byKey(InputScreen.sadrField))
          .focusNode!
          .hasFocus,
      isFalse,
    );
  });

  testWidgets('«سأشكّل بنفسي»: back to the input, the cursor in the first '
      'word that lacks its marks', (tester) async {
    await start(tester);
    final verse = FixtureDiacritizer.verse(0);
    await analyze(tester, verse.sadr, verse.ajuz);

    await tester.tap(find.byKey(SuggestedTashkeelView.markMyselfButton));
    await tester.pumpAndSettle();
    expect(find.byType(ResultScreen), findsNothing);
    final field = tester.widget<TextField>(find.byKey(InputScreen.sadrField));
    expect(field.controller!.text, verse.sadr);
    expect(field.focusNode!.hasFocus, isTrue);
    expect(field.controller!.selection.baseOffset, 1);
    expect(containerOf(tester).read(historyProvider), isEmpty);
  });
}

/// The two halves of the reading shown, as text.
(String, String) _halvesOf(WidgetTester tester) {
  final view = tester.state(find.byType(SuggestedTashkeelView));
  final widget = view.widget as SuggestedTashkeelView;
  final card = tester.widget<SuggestedVerseCard>(
    find.byType(SuggestedVerseCard),
  );
  expect(widget.suggestion.readings, contains(card.reading));
  return (card.reading.sadr, card.reading.ajuz);
}
