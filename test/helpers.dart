import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/app.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/widgets/app_top_bar.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/analysis_providers.dart';
import 'package:mizan_alarood/features/analyzer/result/analyzer_service.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';
import 'package:mizan_alarood/features/analyzer/result/result_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Verses the tests type in.
const qifaSadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ';
const qifaAjuz = 'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ';

/// The same first half with the ya of حَبِيبٍ dropped: a sakin is missing.
const brokenSadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِبٍ وَمَنْزِلِ';

/// An analyzer that works in place: the screens have no need for an isolate.
class InPlaceAnalyzer implements Analyzer {
  bool started = false;
  bool disposed = false;

  @override
  void start() => started = true;

  @override
  Future<AnalysisView> analyze(String sadr, String ajuz) async =>
      analyzeToView(sadr, ajuz);

  @override
  Future<void> dispose() async => disposed = true;
}

/// Everything a view holds, as plain lists and maps, so that two views can
/// be compared.
Map<String, Object?> snapshot(AnalysisView view) => {
  'sadr': view.sadr,
  'ajuz': view.ajuz,
  'headline': view.headline,
  'fits': view.fits,
  'state': view.state,
  'missing': view.missingWords,
  'notes': view.notes,
  'fit': switch (view.fit) {
    null => null,
    final fit => [
      fit.meter,
      fit.form,
      fit.arud,
      fit.arudState,
      fit.darb,
      fit.darbState,
      fit.isMusarra,
      fit.alternatives,
    ],
  },
  'break': switch (view.breakInfo) {
    null => null,
    final info => [
      info.meter,
      info.form,
      info.summary,
      for (final m in info.mismatches)
        [
          m.halfIndex,
          m.halfTitle,
          m.word,
          m.kind,
          m.footName,
          m.expectedSymbols,
          m.actualSymbols,
          m.sentence,
        ],
    ],
  },
  'halves': [
    for (final half in view.halves)
      [
        half.title,
        half.words,
        half.arudiText,
        half.symbols,
        half.brokenWords.toList(),
        half.missingWords,
        for (final foot in half.feet)
          [
            foot.arudiText,
            foot.symbols,
            foot.name,
            foot.changes,
            foot.tone,
            foot.wordIndexes.toList(),
            foot.expectedSymbols,
          ],
      ],
  ],
  'qafiya': switch (view.qafiya) {
    null => null,
    final qafiya => [
      qafiya.text,
      for (final row in qafiya.rows)
        [row.label, row.value, row.note, row.isVerse],
    ],
  },
};

/// Preferences that live in memory, holding [stored] to begin with.
Future<SharedPreferences> memoryPreferences([
  Map<String, Object> stored = const {},
]) {
  SharedPreferences.setMockInitialValues(stored);
  return SharedPreferences.getInstance();
}

/// Starts the whole app, with [overrides] on top of its providers, [stored]
/// as what the device already keeps, and [analyzer] to analyze with: one
/// that works in place unless another is given.
Future<void> pumpApp(
  WidgetTester tester, {
  List<Override> overrides = const [],
  Analyzer? analyzer,
  Map<String, Object> stored = const {},
}) async {
  final preferences = await memoryPreferences(stored);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        analyzerServiceProvider.overrideWith((ref) {
          final service = analyzer ?? InPlaceAnalyzer();
          ref.onDispose(service.dispose);
          return service;
        }),
        ...overrides,
      ],
      child: const MizanAlaroodApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// The providers of the running app.
ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MizanAlaroodApp)));

/// Gives the test a screen of [size] logical pixels.
void setScreen(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// Types a verse on the input screen and asks for its analysis.
Future<void> analyze(WidgetTester tester, String sadr, String ajuz) async {
  await tester.enterText(find.byKey(InputScreen.sadrField), sadr);
  await tester.enterText(find.byKey(InputScreen.ajuzField), ajuz);
  await tester.ensureVisible(find.byKey(InputScreen.analyzeButton));
  await tester.tap(find.byKey(InputScreen.analyzeButton));
  await tester.pumpAndSettle();
}

/// Goes back from the screen on top, by the arrow of its bar.
Future<void> goBack(WidgetTester tester) async {
  final arrow = find.byKey(AppTopBar.backButton);
  await tester.tap(
    arrow.evaluate().isEmpty ? find.byType(BackButton) : arrow.last,
  );
  await tester.pumpAndSettle();
}
