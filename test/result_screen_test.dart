import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/widgets/app_card.dart';
import 'package:mizan_alarood/core/widgets/app_top_bar.dart';
import 'package:mizan_alarood/core/widgets/buttons.dart';
import 'package:mizan_alarood/core/widgets/texts.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_models.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_share.dart';
import 'package:mizan_alarood/features/analyzer/result/result_widgets.dart';
import 'package:mizan_alarood/features/analyzer/result/undiacritized_view.dart';
import 'package:mizan_alarood/features/analyzer/tashkeel/tashkeel_toolbar.dart';
import 'package:mizan_alarood/features/history/history.dart';

import 'helpers.dart';

const _light = AppPalette.light;

VerseWord word(WidgetTester tester, int half, int index) =>
    tester.widget<VerseWord>(find.byKey(VerseCard.wordKey(half, index)));

FootCell foot(WidgetTester tester, int half, int index) =>
    tester.widget<FootCell>(find.byKey(FeetSection.footKey(half, index)));

/// The style of the one [Text] under [finder].
TextStyle styleIn(WidgetTester tester, Finder finder) => tester
    .widget<Text>(find.descendant(of: finder, matching: find.byType(Text)))
    .style!;

/// The fill of the chip behind the word at [half], [index].
Color? wordColor(WidgetTester tester, int half, int index) {
  final chip = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byKey(VerseCard.wordKey(half, index)),
      matching: find.byType(AnimatedContainer),
    ),
  );
  return (chip.decoration! as BoxDecoration).color;
}

/// The fill of the foot cell at [half], [index].
Color? cellColor(WidgetTester tester, int half, int index) {
  final ink = tester.widget<Ink>(
    find.descendant(
      of: find.byKey(FeetSection.footKey(half, index)),
      matching: find.byType(Ink),
    ),
  );
  return (ink.decoration as BoxDecoration?)?.color;
}

Future<void> tapFoot(WidgetTester tester, int half, int index) async {
  final finder = find.byKey(FeetSection.footKey(half, index));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a verse that fits: from the input to its result', (
    tester,
  ) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(tester, qifaSadr, qifaAjuz);

    expect(find.byType(ResultScreen), findsOneWidget);
    // The bar: the way back, the title and share. No bookmark until the
    // library is there to find kept verses in.
    final bar = find.byType(AppTopBar);
    expect(tester.getSize(bar).height, 56);
    expect(
      find.descendant(of: bar, matching: find.text(Strings.resultTitle)),
      findsOneWidget,
    );
    expect(
      tester.widget<AppIconButton>(find.byKey(ResultScreen.shareButton)).icon,
      Icons.ios_share_outlined,
    );
    expect(
      find.descendant(of: bar, matching: find.byType(AppIconButton)),
      findsNWidgets(2),
    );
    expect(find.byIcon(Icons.bookmark_border_outlined), findsNothing);
    expect(find.byIcon(Icons.bookmark_added_outlined), findsNothing);

    // The status line, the meter and what was found, each in its own style.
    final status = find.byType(StatusLine);
    expect(
      find.descendant(of: status, matching: find.text(Strings.soundVerse)),
      findsOneWidget,
    );
    expect(styleIn(tester, status).color, _light.primary);
    expect(styleIn(tester, status).fontSize, 13);
    final statusIcon = tester.widget<Icon>(
      find.descendant(of: status, matching: find.byType(Icon)),
    );
    expect(statusIcon.icon, Icons.check_circle_outline_outlined);
    expect(statusIcon.size, 16);
    expect(statusIcon.color, _light.primary);

    final title = tester.widget<Text>(find.text('البحر الطويل'));
    expect(title.style!.fontSize, 26);
    expect(title.style!.fontWeight, FontWeight.w600);
    final summary = tester.widget<Text>(
      find.text('تام · العروض مقبوضة · الضرب مقبوض'),
    );
    expect(summary.style!.fontSize, 14);
    expect(summary.style!.color, _light.text2);
    expect(find.text(Strings.brokenVerse), findsNothing);
    expect(find.textContaining(Strings.musarra), findsNothing);
    expect(find.byType(MissingBanner), findsNothing);
    expect(find.byType(BreakCard), findsNothing);

    // Both halves are scanned: four feet each, in one card each.
    expect(find.text('تقطيع الصدر'), findsOneWidget);
    expect(find.text('تقطيع العجز'), findsOneWidget);
    expect(find.byType(FootCell), findsNWidgets(8));
    expect(foot(tester, 0, 0).foot.name, 'فعولن');
    expect(foot(tester, 0, 3).foot.tone, FootTone.changed);
    expect(foot(tester, 1, 2).foot.name, 'فعولُ');
    expect(find.text('//0/0/0'), findsNWidgets(2));
    expect(find.text(Strings.tapFootHint), findsOneWidget);

    // The قافية, row by row: only the rows this verse has.
    expect(find.text('حَوْمَلِي'), findsOneWidget);
    expect(find.text('اللام المكسورة · لامية'), findsOneWidget);
    expect(find.text('متداركة · مطلقة'), findsOneWidget);
    expect(find.byKey(QafiyaCard.rowKey(Strings.wasl)), findsOneWidget);
    expect(find.byKey(QafiyaCard.rowKey(Strings.ridf)), findsNothing);
    expect(find.byKey(QafiyaCard.rowKey(Strings.khuruj)), findsNothing);
    // Nothing to note for this verse.
    expect(find.byType(NotesCard), findsNothing);
  });

  testWidgets('the scansion: equal columns, lines between, a pill for a '
      'change', (tester) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(tester, qifaSadr, qifaAjuz);

    final section = find.byType(FeetSection).first;
    final card = find.descendant(of: section, matching: find.byType(AppCard));
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.byType(CardVerticalDivider)),
      findsNWidgets(3),
    );
    // Four columns share what the three lines leave.
    const width = (412 - 2 * 20 - 3) / 4;
    for (var f = 0; f < 4; f++) {
      final cell = tester.getSize(find.byKey(FeetSection.footKey(0, f)));
      expect(cell.width, closeTo(width, 0.01));
    }
    // In Arabic the first foot is the rightmost.
    expect(
      tester.getCenter(find.byKey(FeetSection.footKey(0, 0))).dx,
      greaterThan(tester.getCenter(find.byKey(FeetSection.footKey(0, 3))).dx),
    );

    // In a cell: the letters in Amiri 16, the symbols in mono 11, the name
    // in 13 semibold.
    final first = find.byKey(FeetSection.footKey(0, 0));
    final letters = tester.widget<Text>(
      find.descendant(of: first, matching: find.text('قِفَا نَبْ')),
    );
    expect(letters.style!.fontFamily, AppFonts.verse);
    expect(letters.style!.fontSize, 16);
    final symbolsFinder = find.descendant(
      of: first,
      matching: find.text('//0/0'),
    );
    final symbols = tester.widget<Text>(symbolsFinder);
    expect(symbols.style!.fontFamily, AppFonts.mono);
    expect(symbols.style!.fontSize, 11);
    expect(symbols.style!.color, _light.text2);
    expect(Directionality.of(tester.element(symbolsFinder)), TextDirection.ltr);
    final name = tester.widget<Text>(
      find.descendant(of: first, matching: find.text('فعولن')),
    );
    expect(name.style!.fontSize, 13);
    expect(name.style!.fontWeight, FontWeight.w600);

    // What is sound has no color: only a changed foot carries a pill, and
    // the pill is the only thing in the warn color.
    expect(
      find.descendant(of: first, matching: find.byType(ChangePill)),
      findsNothing,
    );
    expect(cellColor(tester, 0, 0), isNull);
    final changed = find.byKey(FeetSection.footKey(0, 3));
    final pill = find.descendant(
      of: changed,
      matching: find.byType(ChangePill),
    );
    expect(pill, findsOneWidget);
    expect(tester.widget<ChangePill>(pill).label, 'قبض');
    expect(styleIn(tester, pill).color, _light.warn);
    expect(styleIn(tester, pill).fontSize, 11);
    expect(styleIn(tester, pill).fontWeight, FontWeight.w500);
    expect(cellColor(tester, 0, 3), isNull);
    expect(find.byType(ChangePill), findsNWidgets(3));
  });

  testWidgets('a verse that breaks: from the input to its result', (
    tester,
  ) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(tester, brokenSadr, qifaAjuz);

    expect(find.byType(ResultScreen), findsOneWidget);
    final status = find.byType(StatusLine);
    expect(
      find.descendant(of: status, matching: find.text(Strings.brokenVerse)),
      findsOneWidget,
    );
    expect(styleIn(tester, status).color, _light.danger);
    final statusIcon = tester.widget<Icon>(
      find.descendant(of: status, matching: find.byType(Icon)),
    );
    expect(statusIcon.icon, Icons.warning_amber_outlined);
    expect(statusIcon.color, _light.danger);

    expect(find.text('قريب من البحر الطويل'), findsOneWidget);
    expect(find.text('العجز سليم، والكسر في الصدر.'), findsOneWidget);
    expect(find.text(Strings.soundVerse), findsNothing);

    // The explanation says where and how.
    final card = find.byType(BreakCard);
    expect(card, findsOneWidget);
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: card, matching: find.byType(DecoratedBox)).first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, _light.dangerTint);
    expect(decoration.borderRadius, BorderRadius.circular(16));
    final heading = tester.widget<Text>(find.text('الصدر · كلمة «حَبِبٍ»'));
    expect(heading.style!.color, _light.danger);
    expect(heading.style!.fontSize, 14);
    expect(heading.style!.fontWeight, FontWeight.w600);
    // What the meter expects and what the verse has, in mono.
    for (final symbols in ['//0/0', '///0']) {
      final mono = tester.widget<Text>(
        find.descendant(of: card, matching: find.text(symbols)),
      );
      expect(mono.style!.fontFamily, AppFonts.mono);
    }
    expect(
      find.descendant(of: card, matching: find.text(Strings.breakHint)),
      findsOneWidget,
    );

    // The broken word is marked, and no other.
    expect(word(tester, 0, 4).word, 'حَبِبٍ');
    expect(word(tester, 0, 4).broken, isTrue);
    for (final index in [0, 1, 2, 3, 5]) {
      expect(word(tester, 0, index).broken, isFalse);
    }
    expect(word(tester, 1, 0).broken, isFalse);
    final brokenWord = find.byKey(VerseCard.wordKey(0, 4));
    expect(styleIn(tester, brokenWord).color, _light.danger);
    expect(wordColor(tester, 0, 4), _light.dangerTint);
    final chip = tester.widget<AnimatedContainer>(
      find.descendant(of: brokenWord, matching: find.byType(AnimatedContainer)),
    );
    final underline =
        (chip.foregroundDecoration! as BoxDecoration).border! as Border;
    expect(underline.bottom.width, 2);
    expect(underline.bottom.color, _light.danger);

    // So is the broken foot: its name gives way to «مكسورة».
    expect(foot(tester, 0, 2).foot.tone, FootTone.broken);
    expect(foot(tester, 0, 0).foot.tone, FootTone.plain);
    expect(find.byType(FootCell), findsNWidgets(8));
    final brokenCell = find.byKey(FeetSection.footKey(0, 2));
    expect(cellColor(tester, 0, 2), _light.dangerTint);
    expect(cellColor(tester, 0, 0), isNull);
    final cellName = tester.widget<Text>(
      find.descendant(of: brokenCell, matching: find.text(Strings.brokenFoot)),
    );
    expect(cellName.style!.color, _light.danger);
    expect(
      find.descendant(of: brokenCell, matching: find.text('فعولن')),
      findsNothing,
    );
    expect(find.text(Strings.brokenFoot), findsOneWidget);
  });

  testWidgets('the symbols keep their order inside the Arabic sentence', (
    tester,
  ) async {
    for (final width in [412.0, 360.0]) {
      setScreen(tester, Size(width, 2000));
      await pumpApp(tester);
      await analyze(tester, brokenSadr, qifaAjuz);
      final card = find.byType(BreakCard);

      // Each run is a left-to-right island in mono, its glyphs from left to
      // right in the order they are written.
      final expected = find.descendant(of: card, matching: find.text('//0/0'));
      final found = find.descendant(of: card, matching: find.text('///0'));
      for (final run in [expected, found]) {
        expect(run, findsOneWidget);
        expect(
          tester.widget<MonoText>(
            find.ancestor(of: run, matching: find.byType(MonoText)),
          ),
          isNotNull,
        );
        expect(Directionality.of(tester.element(run)), TextDirection.ltr);
        expect(tester.widget<Text>(run).style!.fontFamily, AppFonts.mono);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: run, matching: find.byType(RichText)),
        );
        final text = paragraph.text.toPlainText();
        var previous = double.negativeInfinity;
        for (var i = 0; i < text.length; i++) {
          final x = paragraph
              .getOffsetForCaret(TextPosition(offset: i), Rect.zero)
              .dx;
          expect(x, greaterThan(previous), reason: '"$text" at $i, $width');
          previous = x;
        }
      }

      // The sentence reads in its order, right to left and line by line:
      // the foot, what it expects, what the verse has, then what is wrong.
      final sentence = tester.renderObject<RenderParagraph>(
        find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains('«فعولن»'),
        ),
      );
      final plain = sentence.text.toPlainText();
      Rect textRect(String part) {
        final start = plain.indexOf(part);
        expect(start, isNonNegative, reason: part);
        final boxes = sentence.getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + part.length),
        );
        final box = boxes.first.toRect();
        return box.shift(sentence.localToGlobal(Offset.zero));
      }

      final order = [
        ('«فعولن»', textRect('«فعولن»')),
        ('//0/0', tester.getRect(expected)),
        ('البيت', textRect('البيت')),
        ('///0', tester.getRect(found)),
        ('ناقص', textRect('ناقص')),
      ];
      for (var i = 1; i < order.length; i++) {
        final (beforeName, before) = order[i - 1];
        final (afterName, after) = order[i];
        final sameLine = (before.center.dy - after.center.dy).abs() < 8;
        expect(
          sameLine
              ? before.left >= after.right - 0.5
              : before.center.dy < after.center.dy,
          isTrue,
          reason: '$beforeName comes before $afterName at $width',
        );
      }
      await goBack(tester);
    }
  });

  testWidgets('tapping a foot highlights the words it spans', (tester) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(tester, qifaSadr, qifaAjuz);

    bool lit(int half, int index) => word(tester, half, index).highlighted;
    expect([for (var i = 0; i < 6; i++) lit(0, i)], everyElement(isFalse));

    // قِفَا نَبْ: the first word and the start of the second.
    await tapFoot(tester, 0, 0);
    expect(
      [for (var i = 0; i < 6; i++) lit(0, i)],
      [true, true, false, false, false, false],
    );
    expect([for (var i = 0; i < 5; i++) lit(1, i)], everyElement(isFalse));
    expect(foot(tester, 0, 0).selected, isTrue);

    // The tapped cell: a tint and a ring of 1.5 inside it.
    expect(cellColor(tester, 0, 0), _light.primaryTint);
    final ring = tester.widget<Container>(
      find
          .descendant(
            of: find.byKey(FeetSection.footKey(0, 0)),
            matching: find.byType(Container),
          )
          .first,
    );
    final border =
        (ring.foregroundDecoration! as BoxDecoration).border! as Border;
    expect(border.top.width, 1.5);
    expect(border.top.color, _light.primary);
    // Its words take the same tint in the verse card.
    expect(wordColor(tester, 0, 0), _light.primaryTint);
    expect(wordColor(tester, 0, 2), isNull);

    // كِ مِنْ ذِكْرَى: the end of the second word and the next two.
    await tapFoot(tester, 0, 1);
    expect(
      [for (var i = 0; i < 6; i++) lit(0, i)],
      [false, true, true, true, false, false],
    );
    expect(foot(tester, 0, 0).selected, isFalse);
    expect(cellColor(tester, 0, 0), isNull);

    // A foot of the second half lights words of the second half only.
    await tapFoot(tester, 1, 3);
    expect([for (var i = 0; i < 6; i++) lit(0, i)], everyElement(isFalse));
    expect(
      [for (var i = 0; i < 5; i++) lit(1, i)],
      [false, false, false, false, true],
    );

    // Tapping it again clears the highlight.
    await tapFoot(tester, 1, 3);
    expect([for (var i = 0; i < 5; i++) lit(1, i)], everyElement(isFalse));
    expect(foot(tester, 1, 3).selected, isFalse);
  });

  testWidgets('the verse card: Amiri 21 on 38, padded 20 by 16', (
    tester,
  ) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(tester, qifaSadr, qifaAjuz);

    final style = styleIn(tester, find.byKey(VerseCard.wordKey(0, 0)));
    expect(style.fontFamily, AppFonts.verse);
    expect(style.fontSize, 21);
    expect(style.fontSize! * style.height!, closeTo(38, 0.01));
    final padding = tester.widget<Padding>(
      find
          .descendant(
            of: find.byType(VerseCard),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(
      padding.padding,
      const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
    );
  });

  testWidgets('the arudi writing is shown on demand', (tester) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(tester, qifaSadr, qifaAjuz);

    const arudi = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبِنْ وَمَنْزِلِي';
    expect(find.text(arudi), findsNothing);
    final row = find.ancestor(
      of: find.text(Strings.arudiWriting),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(row).height, 56);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.text(arudi), findsOneWidget);
    expect(find.text('//0/0//0/0/0//0/0//0//0'), findsOneWidget);

    // The row itself turns it off again.
    await tester.tap(find.text(Strings.arudiWriting));
    await tester.pumpAndSettle();
    expect(find.text(arudi), findsNothing);
  });

  testWidgets('the قافية: rows of 48, the label then the value', (
    tester,
  ) async {
    setScreen(tester, const Size(412, 2400));
    await pumpApp(tester);
    await analyze(
      tester,
      'عَلَى قَدْرِ أَهْلِ الْعَزْمِ تَأْتِي الْعَزَائِمُ',
      'وَتَأْتِي عَلَى قَدْرِ الْكِرَامِ الْمَكَارِمُ',
    );

    final labels = [
      Strings.qafiya,
      Strings.rawi,
      Strings.qafiyaType,
      Strings.tasisAndDakhil,
      Strings.wasl,
    ];
    for (final label in labels) {
      final row = find.byKey(QafiyaCard.rowKey(label));
      expect(row, findsOneWidget, reason: label);
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      final text = tester.widget<Text>(
        find.descendant(of: row, matching: find.text(label)),
      );
      expect(text.style!.fontSize, 14);
      expect(text.style!.color, _light.text2);
    }
    expect(
      find.descendant(
        of: find.byType(QafiyaCard),
        matching: find.byType(CardDivider),
      ),
      findsNWidgets(labels.length - 1),
    );
    final value = tester.widget<Text>(find.text('الميم المضمومة · ميمية'));
    expect(value.style!.fontSize, 15);
    expect(find.text('الألف · الراء'), findsOneWidget);
    // The قافية itself is set as verse.
    final verse = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(QafiyaCard.rowKey(Strings.qafiya)),
            matching: find.byType(Text),
          ),
        )
        .last;
    expect(verse.style!.fontFamily, AppFonts.verse);
    expect(verse.style!.fontSize, 19);
  });

  testWidgets('a bare word in a verse that still fits: a banner names it', (
    tester,
  ) async {
    setScreen(tester, const Size(412, 2400));
    await pumpApp(tester);
    await analyze(
      tester,
      'انَا الَّذِي نَظَرَ الْأَعْمَى إِلَى أَدَبِي',
      'وَأَسْمَعَتْ كَلِمَاتِي مَنْ بِهِ صَمَمُ',
    );

    expect(find.byType(UndiacritizedView), findsNothing);
    expect(find.text('البحر البسيط'), findsOneWidget);
    final banner = find.byType(MissingBanner);
    expect(banner, findsOneWidget);
    expect(tester.widget<MissingBanner>(banner).words, ['انَا']);
    expect(find.textContaining('«انَا»'), findsOneWidget);
    expect(styleIn(tester, banner).color, _light.warn);
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: banner, matching: find.byType(DecoratedBox)),
    );
    expect((box.decoration as BoxDecoration).color, _light.warnTint);
    // Above the verse card, which itself stays plain.
    expect(
      tester.getBottomLeft(banner).dy,
      lessThan(tester.getTopLeft(find.byType(VerseCard)).dy),
    );
    expect(word(tester, 0, 0).missing, isFalse);

    // The notes are there, closed until tapped.
    expect(find.byType(NotesCard), findsOneWidget);
    final note = find.textContaining('في «انَا»');
    expect(note, findsNothing);
    await tester.tap(find.text(Strings.notes));
    await tester.pumpAndSettle();
    expect(note, findsOneWidget);
    await tester.tap(find.text(Strings.notes));
    await tester.pumpAndSettle();
    expect(note, findsNothing);
  });

  testWidgets('تصريع and other candidates are shown', (tester) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(
      tester,
      'بَانَتْ سُعَادُ فَقَلْبِي الْيَوْمَ مَتْبُولُ',
      'مُتَيَّمٌ إِثْرَهَا لَمْ يُفْدَ مَكْبُولُ',
    );
    expect(find.text('البحر البسيط'), findsOneWidget);
    expect(
      find.text('تام · العروض مقطوعة · الضرب مقطوع · مصرّع'),
      findsOneWidget,
    );

    await goBack(tester);
    expect(find.byType(InputScreen), findsOneWidget);
    await analyze(
      tester,
      'دَارٌ لِسَلْمَى إِذْ سُلَيْمَى جَارَةٌ',
      'قَفْرٌ تُرَى آيَاتُهَا مِثْلَ الزُّبُرْ',
    );
    expect(find.text('البحر الرجز'), findsOneWidget);
    expect(find.text('ويحتمل: الكامل تام'), findsOneWidget);
  });

  testWidgets('an alternative rawi is said under the rawi', (tester) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(
      tester,
      qifaSadr,
      'وَإِنِّي لَمَشْغُوفٌ بِحُبِّكِ يَا قَلْبِي',
    );
    final row = find.byKey(QafiyaCard.rowKey(Strings.rawi));
    expect(
      find.descendant(of: row, matching: find.text('الباء المكسورة · بائية')),
      findsOneWidget,
    );
    final caption = tester.widget<Text>(
      find.descendant(of: row, matching: find.text('أو: الياء')),
    );
    expect(caption.style!.fontSize, 12);
    expect(caption.style!.color, _light.text2);
  });

  group('the undiacritized state', () {
    const bareSadr = 'قفا نبك من ذكرى حَبِيبٍ ومنزل';

    testWidgets('replaces the result of a verse most of which is bare', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 915));
      await pumpApp(tester);
      await analyze(tester, bareSadr, qifaAjuz);

      expect(find.byType(UndiacritizedView), findsOneWidget);
      expect(find.byType(ResultView), findsNothing);
      expect(find.byType(FootCell), findsNothing);
      expect(find.byType(StatusLine), findsNothing);
      // Nothing was weighed: nothing to share, to keep or to remember.
      expect(find.byKey(ResultScreen.shareButton), findsNothing);
      expect(containerOf(tester).read(historyProvider), isEmpty);

      // The icon on its tinted square of 48, corners of 14.
      final icon = find.byIcon(Icons.edit_note_outlined);
      expect(tester.widget<Icon>(icon).color, _light.warn);
      final squareFinder = find
          .ancestor(of: icon, matching: find.byType(Container))
          .first;
      expect(tester.getSize(squareFinder), const Size(48, 48));
      final decoration =
          tester.widget<Container>(squareFinder).decoration! as BoxDecoration;
      expect(decoration.color, _light.warnTint);
      expect(decoration.borderRadius, BorderRadius.circular(14));

      expect(
        tester.widget<Text>(find.text(Strings.missingTitle)).style!.fontSize,
        24,
      );
      expect(
        tester
            .widget<Text>(find.text(Strings.missingExplanation))
            .style!
            .fontSize,
        14,
      );

      // The bare words, and only they, in the warn color on its tint.
      expect(
        [for (var i = 0; i < 6; i++) word(tester, 0, i).missing],
        [true, true, true, true, false, true],
      );
      expect([
        for (var i = 0; i < 5; i++) word(tester, 1, i).missing,
      ], everyElement(isFalse));
      expect(
        styleIn(tester, find.byKey(VerseCard.wordKey(0, 2))).color,
        _light.warn,
      );
      expect(wordColor(tester, 0, 2), _light.warnTint);
      expect(
        styleIn(tester, find.byKey(VerseCard.wordKey(0, 4))).color,
        _light.text,
      );
      expect(wordColor(tester, 0, 4), isNull);

      // «من» and «ذكرى» stand together, both marked: two chips, not one.
      for (final index in [2, 3]) {
        final chip = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byKey(VerseCard.wordKey(0, index)),
            matching: find.byType(AnimatedContainer),
          ),
        );
        expect(chip.margin, const EdgeInsets.symmetric(horizontal: 2));
        expect(
          (chip.decoration! as BoxDecoration).borderRadius,
          BorderRadius.circular(4),
        );
      }
      Rect chipRect(int index) => tester.getRect(
        find
            .descendant(
              of: find.byKey(VerseCard.wordKey(0, index)),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final min = chipRect(2);
      final dhikra = chipRect(3);
      // On one line, «من» to the right of «ذكرى», a gap of two margins.
      expect(min.center.dy, dhikra.center.dy);
      expect(min.left - dhikra.right, closeTo(4, 0.01));

      final count = tester.widget<Text>(
        find.text('٥ كلمات من ١١ تحتاج إلى تشكيل.'),
      );
      expect(count.style!.fontSize, 12);

      // The two actions at the bottom of the screen.
      final complete = find.byKey(UndiacritizedView.completeButton);
      final why = find.byKey(UndiacritizedView.whyButton);
      expect(tester.getSize(complete).height, 52);
      expect(
        tester.getTopLeft(why).dy,
        greaterThan(tester.getBottomLeft(complete).dy),
      );
      expect(tester.getBottomLeft(why).dy, lessThanOrEqualTo(915));
      expect(tester.getBottomLeft(why).dy, greaterThan(915 - 60));
    });

    testWidgets('also stands for a verse that fits none with one bare word', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 915));
      await pumpApp(tester);
      await analyze(
        tester,
        'قِفَا نَبْكِ من ذِكْرَى حَبِبٍ وَمَنْزِلِ',
        qifaAjuz,
      );

      expect(find.byType(UndiacritizedView), findsOneWidget);
      expect(find.text(Strings.brokenVerse), findsNothing);
      expect(word(tester, 0, 2).missing, isTrue);
      // Nothing is called broken before the verse can be weighed: not the
      // word that would break the half, nor the bare one.
      for (var i = 0; i < 6; i++) {
        expect(word(tester, 0, i).broken, isFalse, reason: 'word $i');
      }
      expect(
        styleIn(tester, find.byKey(VerseCard.wordKey(0, 2))).color,
        _light.warn,
      );
      expect(wordColor(tester, 0, 4), isNull);
      expect(find.text('كلمة واحدة من ١١ تحتاج إلى تشكيل.'), findsOneWidget);
    });

    testWidgets('«أكمل التشكيل» goes back to the input, the cursor in the '
        'first bare word', (tester) async {
      setScreen(tester, const Size(412, 915));
      await pumpApp(tester);
      const sadr = 'قِفَا نَبْكِ من ذكرى حَبِيبٍ ومنزل';
      await analyze(tester, sadr, qifaAjuz);
      expect(find.byType(UndiacritizedView), findsOneWidget);

      await tester.tap(find.byKey(UndiacritizedView.completeButton));
      await tester.pumpAndSettle();

      expect(find.byType(ResultScreen), findsNothing);
      expect(find.byType(InputScreen), findsOneWidget);
      final field = tester.widget<TextField>(find.byKey(InputScreen.sadrField));
      expect(field.controller!.text, sadr);
      expect(field.focusNode!.hasFocus, isTrue);
      final cursor = field.controller!.selection.baseOffset;
      expect(sadr.substring(cursor - 1, cursor + 1), 'من');
      // Ready to be vowelled, once the keyboard is up.
      await openKeyboard(tester);
      expect(find.byType(TashkeelToolbar), findsOneWidget);
    });

    testWidgets('a verse opened from the history is put in the fields too', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 915));
      const bareAjuz = 'بسقط اللوى بين الدخول فحومل';
      await pumpApp(
        tester,
        stored: {
          PreferenceKeys.history:
              '[{"sadr":"$qifaSadr","ajuz":"$bareAjuz",'
              '"headline":"الطويل","fits":true}]',
        },
      );
      // The fields hold another verse than the one about to be opened.
      await tester.enterText(find.byKey(InputScreen.sadrField), 'شيء آخر');
      await tester.tap(find.text(qifaSadr));
      await tester.pumpAndSettle();
      expect(find.byType(UndiacritizedView), findsOneWidget);

      await tester.tap(find.byKey(UndiacritizedView.completeButton));
      await tester.pumpAndSettle();
      final sadr = tester.widget<TextField>(find.byKey(InputScreen.sadrField));
      final ajuz = tester.widget<TextField>(find.byKey(InputScreen.ajuzField));
      expect(sadr.controller!.text, qifaSadr);
      expect(ajuz.controller!.text, bareAjuz);
      // The first bare word is in the second half.
      expect(ajuz.focusNode!.hasFocus, isTrue);
      expect(ajuz.controller!.selection.baseOffset, 1);
    });

    testWidgets('«لماذا يحتاج البيت إلى التشكيل؟» opens a sheet of three '
        'sentences', (tester) async {
      setScreen(tester, const Size(412, 915));
      await pumpApp(tester);
      await analyze(tester, bareSadr, qifaAjuz);
      expect(Strings.whyTashkeelAnswer, hasLength(3));
      expect(find.text(Strings.whyTashkeelAnswer.first), findsNothing);

      await tester.tap(find.byKey(UndiacritizedView.whyButton));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      for (final sentence in Strings.whyTashkeelAnswer) {
        expect(find.text(sentence), findsOneWidget);
      }

      // A tap outside closes it.
      await tester.tapAt(const Offset(200, 100));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(UndiacritizedView), findsOneWidget);
    });
  });

  group('the actions of the bar', () {
    testWidgets('share hands the result over as text', (tester) async {
      final shared = <String>[];
      setScreen(tester, const Size(412, 2000));
      await pumpApp(
        tester,
        overrides: [
          shareTextProvider.overrideWithValue((text) async => shared.add(text)),
        ],
      );
      await analyze(tester, qifaSadr, qifaAjuz);
      await tester.tap(find.byKey(ResultScreen.shareButton));
      await tester.pump();

      final text = shared.single;
      expect(text, startsWith('$qifaSadr\n$qifaAjuz\n'));
      expect(text, contains('البحر الطويل · تام · العروض مقبوضة'));
      expect(text, contains('الصدر: فعولن مفاعيلن فعولن مفاعلن'));
      expect(text, contains('الرويّ: اللام المكسورة · لامية'));
      expect(text, endsWith(Strings.appName));
    });

    testWidgets('a broken verse is shared with where it breaks', (
      tester,
    ) async {
      final shared = <String>[];
      setScreen(tester, const Size(412, 2000));
      await pumpApp(
        tester,
        overrides: [
          shareTextProvider.overrideWithValue((text) async => shared.add(text)),
        ],
      );
      await analyze(tester, brokenSadr, qifaAjuz);
      await tester.tap(find.byKey(ResultScreen.shareButton));
      await tester.pump();
      expect(shared.single, contains('في البيت كسر · قريب من البحر الطويل'));
      expect(shared.single, contains('الصدر · كلمة «حَبِبٍ»'));
      // The symbols keep their order wherever the text is pasted.
      expect(shared.single, contains('(\u2066//0/0\u2069)'));
      expect(shared.single, contains('(\u2066///0\u2069)'));
    });
  });

  testWidgets('what cannot be scanned is said plainly', (tester) async {
    await pumpApp(tester);
    await analyze(tester, 'abc', '123');
    expect(find.text(Strings.nothingToScan), findsOneWidget);
    expect(find.byKey(ResultScreen.shareButton), findsNothing);
    expect(containerOf(tester).read(historyProvider), isEmpty);
  });

  testWidgets('a verse typed with a Persian keyboard, or as a PDF gives it, '
      'is the verse typed plainly', (tester) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    // قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ with a Persian ی and ک, and
    // the second half with every letter in a presentation form.
    final sadr = qifaSadr.replaceAll('ي', '\u06CC').replaceAll('ك', '\u06A9');
    const ajuz =
        '\uFE91\u0650\uFEB4\u0650\uFED8\u0652\uFEC2\u0650 '
        '\uFE8D\uFEDF\uFEE0\u0650\u0651\uFEEE\u064E\uFEEF '
        '\uFE91\u064E\uFEF4\u0652\uFEE6\u064E '
        '\uFE8D\uFEDF\uFEAA\u064E\u0651\uFEA7\u064F\uFEEE\uFEDD\u0650 '
        '\uFED3\u064E\uFEA4\u064E\uFEEE\u0652\uFEE3\u064E\uFEDE\u0650';
    expect(sadr, isNot(qifaSadr));
    await analyze(tester, sadr, ajuz);

    // The result is that of the plain verse, and holds its text: what is
    // kept, shared or put back in the fields is written in plain letters.
    final screen = tester.widget<ResultScreen>(find.byType(ResultScreen));
    expect(screen.verse.sadr, qifaSadr);
    expect(screen.verse.ajuz, qifaAjuz);
    expect(find.text(Strings.soundVerse), findsOneWidget);
    expect(find.text('البحر الطويل'), findsOneWidget);
    final kept = containerOf(tester).read(historyProvider).single;
    expect(kept.sadr, qifaSadr);
    expect(kept.ajuz, qifaAjuz);
  });
}
