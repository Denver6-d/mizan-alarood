// Numbers in Arabic prose are written in Arabic-Indic digits (٠ to ٩). The
// symbols of a scansion keep their "/" and "0", and the version keeps its
// Western digits: both are set in mono, and only there may 0 to 9 appear.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/router/app_router.dart';
import 'package:mizan_alarood/core/router/app_routes.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/widgets/texts.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_share.dart';
import 'package:mizan_alarood/features/analyzer/result/result_widgets.dart';
import 'package:mizan_alarood/features/analyzer/result/undiacritized_view.dart';
import 'package:mizan_alarood/features/history/history.dart';
import 'package:mizan_alarood/features/settings/settings_screen.dart';

import 'helpers.dart';

final _western = RegExp('[0-9]');

/// The text of every [Text] on screen that is not a run of symbols set in
/// mono.
List<String> prose(WidgetTester tester) {
  final mono = find.descendant(
    of: find.byType(MonoText),
    matching: find.byType(Text),
  );
  final inMono = mono.evaluate().map((element) => element.widget).toSet();
  return [
    for (final element in find.byType(Text).evaluate())
      if (!inMono.contains(element.widget))
        switch (element.widget as Text) {
          Text(data: final data?) => data,
          Text(textSpan: final span?) => span.toPlainText(
            includePlaceholders: false,
          ),
          _ => '',
        },
  ];
}

void expectArabicDigits(WidgetTester tester, String screen) {
  final texts = prose(tester);
  expect(texts, isNotEmpty, reason: screen);
  for (final text in texts) {
    expect(text, isNot(contains(_western)), reason: '$screen: «$text»');
  }
}

void main() {
  testWidgets('every screen writes its numbers in Arabic-Indic digits', (
    tester,
  ) async {
    setScreen(tester, const Size(412, 2400));
    final shared = <String>[];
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
      overrides: [
        shareTextProvider.overrideWithValue((text) async => shared.add(text)),
      ],
    );
    expectArabicDigits(tester, 'الميزان');

    // A result with notes: their number is counted in the card.
    await analyze(
      tester,
      'انَا الَّذِي نَظَرَ الْأَعْمَى إِلَى أَدَبِي',
      'وَأَسْمَعَتْ كَلِمَاتِي مَنْ بِهِ صَمَمُ',
    );
    expect(find.byType(NotesCard), findsOneWidget);
    expect(find.text('١'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.tap(find.text(Strings.notes));
    await tester.pumpAndSettle();
    expectArabicDigits(tester, 'النتيجة');
    await goBack(tester);

    // A broken verse: its symbols are in mono, the rest is prose.
    await analyze(tester, brokenSadr, qifaAjuz);
    expect(find.byType(BreakCard), findsOneWidget);
    expectArabicDigits(tester, 'النتيجة، بيت مكسور');
    await tester.tap(find.byIcon(Icons.ios_share_outlined));
    await tester.pump();
    // What is shared keeps its symbols, each in its isolate, and nothing
    // else in Western digits.
    final outside = shared.single.replaceAll(
      RegExp('\u2066[^\u2069]*\u2069'),
      '',
    );
    expect(outside, isNot(contains(_western)));
    await goBack(tester);

    // A verse to be vowelled first: «٣ كلمات من ١١».
    await analyze(tester, 'قِفَا نَبْكِ من ذكرى حَبِيبٍ ومنزل', qifaAjuz);
    expect(find.byType(UndiacritizedView), findsOneWidget);
    expect(find.text('٣ كلمات من ١١ تحتاج إلى تشكيل.'), findsOneWidget);
    expectArabicDigits(tester, 'التشكيل ناقص');
    await goBack(tester);

    final router = containerOf(tester).read(routerProvider);
    router.go(AppRoutes.meters);
    await tester.pumpAndSettle();
    expectArabicDigits(tester, 'البحور');
    router.go(AppRoutes.meter(7));
    await tester.pumpAndSettle();
    expectArabicDigits(tester, 'البحر الرجز');

    router.go(AppRoutes.analyzer);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(InputScreen.settingsButton));
    await tester.pumpAndSettle();
    expectArabicDigits(tester, 'الإعدادات');
    expect(find.text('ميزان العروض · © ٢٠٢٦ Denver'), findsOneWidget);
    // The version alone keeps its Western digits, set in mono.
    final version = find.descendant(
      of: find.byKey(SettingsScreen.versionTile),
      matching: find.byType(MonoText),
    );
    expect(tester.widget<MonoText>(version).symbols, Strings.appVersion);

    router.go(AppRoutes.privacy);
    await tester.pumpAndSettle();
    expectArabicDigits(tester, 'سياسة الخصوصية');
  });
}
