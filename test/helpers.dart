import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/app.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/analysis_runner.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Verses the tests type in.
const qifaSadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ';
const qifaAjuz = 'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ';

/// The same first half with the ya of حَبِيبٍ dropped: a sakin is missing.
const brokenSadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِبٍ وَمَنْزِلِ';

/// The analysis run in place: tests have no need for an isolate.
final inPlaceAnalysis = analysisRunnerProvider.overrideWithValue(
  (sadr, ajuz) async => analyzeToView(sadr, ajuz),
);

/// Preferences that live in memory, holding [stored] to begin with.
Future<SharedPreferences> memoryPreferences([
  Map<String, Object> stored = const {},
]) {
  SharedPreferences.setMockInitialValues(stored);
  return SharedPreferences.getInstance();
}

/// Starts the whole app, with [overrides] on top of its providers and
/// [stored] as what the device already keeps.
Future<void> pumpApp(
  WidgetTester tester, {
  List<Override> overrides = const [],
  Map<String, Object> stored = const {},
}) async {
  final preferences = await memoryPreferences(stored);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        inPlaceAnalysis,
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
