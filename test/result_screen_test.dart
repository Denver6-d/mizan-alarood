import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_models.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_widgets.dart';

import 'helpers.dart';

VerseWord word(WidgetTester tester, int half, int index) =>
    tester.widget<VerseWord>(find.byKey(VerseCard.wordKey(half, index)));

FootCell foot(WidgetTester tester, int half, int index) =>
    tester.widget<FootCell>(find.byKey(FeetSection.footKey(half, index)));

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
    expect(find.text(Strings.resultTitle), findsOneWidget);
    // The meter, its form, the عروض and the ضرب.
    expect(find.text('الطويل'), findsOneWidget);
    expect(find.text('تام'), findsOneWidget);
    expect(find.text('العروض: مفاعلن (قبض)'), findsOneWidget);
    expect(find.text('الضرب: مفاعلن (قبض)'), findsOneWidget);
    expect(find.text(Strings.brokenVerse), findsNothing);
    expect(find.text(Strings.musarra), findsNothing);
    expect(find.text(Strings.incompleteTashkeel), findsNothing);

    // Both halves are scanned: four feet each.
    expect(find.text('تقطيع الصدر'), findsOneWidget);
    expect(find.text('تقطيع العجز'), findsOneWidget);
    expect(find.byType(FootCell), findsNWidgets(8));
    expect(foot(tester, 0, 0).foot.name, 'فعولن');
    expect(foot(tester, 0, 3).foot.tone, FootTone.changed);
    expect(foot(tester, 1, 2).foot.name, 'فعولُ');
    expect(find.text('//0/0/0'), findsNWidgets(2));

    // The قافية card.
    expect(find.text(Strings.qafiya), findsOneWidget);
    expect(find.text('حَوْمَلِي'), findsOneWidget);
    expect(find.text('لامية مكسورة'), findsOneWidget);
    expect(find.text('الرويّ: لِ'), findsOneWidget);
    expect(find.text('الوصل: ي'), findsOneWidget);
    expect(find.text('متدارك'), findsOneWidget);
    expect(find.text('مطلقة'), findsOneWidget);
    // Nothing to note for this verse.
    expect(find.byType(NotesCard), findsNothing);
  });

  testWidgets('a verse that breaks: from the input to its result', (
    tester,
  ) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(tester, brokenSadr, qifaAjuz);

    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text(Strings.brokenVerse), findsOneWidget);
    expect(find.text('الأقرب: الطويل (تام)'), findsOneWidget);
    expect(find.text('العروض: مفاعلن (قبض)'), findsNothing);

    // The error card says where and how.
    expect(find.byType(MismatchCard), findsOneWidget);
    expect(find.text('في الصدر، عند «حَبِبٍ»: ساكن ناقص.'), findsOneWidget);
    expect(find.text('المنتظر: فعولن'), findsOneWidget);
    expect(find.text('الموجود:'), findsOneWidget);

    // The broken word is marked, and no other.
    expect(word(tester, 0, 4).word, 'حَبِبٍ');
    expect(word(tester, 0, 4).broken, isTrue);
    for (final index in [0, 1, 2, 3, 5]) {
      expect(word(tester, 0, index).broken, isFalse);
    }
    expect(word(tester, 1, 0).broken, isFalse);

    // So is the broken foot.
    expect(foot(tester, 0, 2).foot.tone, FootTone.broken);
    expect(foot(tester, 0, 0).foot.tone, FootTone.plain);
    expect(find.byType(FootCell), findsNWidgets(8));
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

    // كِ مِنْ ذِكْرَى: the end of the second word and the next two.
    await tapFoot(tester, 0, 1);
    expect(
      [for (var i = 0; i < 6; i++) lit(0, i)],
      [false, true, true, true, false, false],
    );
    expect(foot(tester, 0, 0).selected, isFalse);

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

  testWidgets('the arudi writing is shown on demand', (tester) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(tester, qifaSadr, qifaAjuz);

    const arudi = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبِنْ وَمَنْزِلِي';
    expect(find.text(arudi), findsNothing);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.text(arudi), findsOneWidget);
    expect(find.text('//0/0//0/0/0//0/0//0//0'), findsOneWidget);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.text(arudi), findsNothing);
  });

  testWidgets('a verse without full tashkeel gets the banner and its notes', (
    tester,
  ) async {
    setScreen(tester, const Size(412, 2400));
    await pumpApp(tester);
    await analyze(
      tester,
      'قفا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ',
      qifaAjuz,
    );

    expect(find.text(Strings.incompleteTashkeel), findsOneWidget);
    expect(find.byType(NotesCard), findsOneWidget);
    const note = 'في «قفا»: حرف بلا حركة، فعُدّ ساكناً.';
    expect(find.text(note), findsNothing);
    await tester.tap(find.textContaining(Strings.notes));
    await tester.pumpAndSettle();
    expect(find.text(note), findsOneWidget);
  });

  testWidgets('تصريع and other candidates are shown', (tester) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(
      tester,
      'بَانَتْ سُعَادُ فَقَلْبِي الْيَوْمَ مَتْبُولُ',
      'مُتَيَّمٌ إِثْرَهَا لَمْ يُفْدَ مَكْبُولُ',
    );
    expect(find.text('البسيط'), findsOneWidget);
    expect(find.text(Strings.musarra), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(InputScreen), findsOneWidget);
    await analyze(
      tester,
      'دَارٌ لِسَلْمَى إِذْ سُلَيْمَى جَارَةٌ',
      'قَفْرٌ تُرَى آيَاتُهَا مِثْلَ الزُّبُرْ',
    );
    expect(find.text('الرجز'), findsOneWidget);
    expect(find.text('ويحتمل: الكامل تام'), findsOneWidget);
  });

  testWidgets('an alternative rawi is shown beside the rawi', (tester) async {
    setScreen(tester, const Size(412, 2000));
    await pumpApp(tester);
    await analyze(tester, 'يَا عَيْنِي', 'يَا قَلْبِي');
    expect(find.text('الرويّ: بِ'), findsOneWidget);
    expect(find.text('أو: ي'), findsOneWidget);
  });
}
