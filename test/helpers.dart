import 'dart:convert';
import 'dart:io';

import 'package:arood_engine/arood_engine.dart';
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
import 'package:mizan_alarood/features/analyzer/suggest/repair.dart';
import 'package:mizan_alarood/features/analyzer/suggest/shakkala.dart';
import 'package:mizan_alarood/features/analyzer/suggest/suggestion.dart';
import 'package:mizan_alarood/features/analyzer/verse_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Verses the tests type in.
const qifaSadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ';
const qifaAjuz = 'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ';

/// The same first half with the ya of حَبِيبٍ dropped: a sakin is missing.
const brokenSadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِبٍ وَمَنْزِلِ';

/// An analyzer that works in place: the screens have no need for an isolate.
///
/// It suggests with [diacritizer] when it has one, and suggests nothing
/// otherwise, as when the model cannot be run.
class InPlaceAnalyzer implements Analyzer {
  InPlaceAnalyzer({this.diacritizer});

  final Diacritizer? diacritizer;
  bool started = false;
  bool disposed = false;

  /// The verses a suggestion was asked for.
  final List<VerseText> suggested = [];

  @override
  void start() => started = true;

  @override
  Future<AnalysisView> analyze(
    String sadr,
    String ajuz, {
    String? meter,
  }) async => analyzeToView(sadr, ajuz, meter);

  @override
  Future<SuggestionView> suggest(String sadr, String ajuz) async {
    suggested.add(VerseText(sadr, ajuz));
    final diacritizer = this.diacritizer;
    if (diacritizer == null) return const SuggestionView.unavailable();
    return suggestTashkeel(diacritizer, sadr, ajuz);
  }

  @override
  Future<RepairView> repair(String sadr, String ajuz) async {
    final diacritizer = this.diacritizer;
    if (diacritizer == null) return const RepairView.none();
    return repairMarks(diacritizer, sadr, ajuz);
  }

  @override
  Future<void> dispose() async => disposed = true;
}

/// A diacritizer that gives, for the lines of set A, the probabilities the
/// model gave them (the engine's fixture), and a flat row for anything else.
class FixtureDiacritizer implements Diacritizer {
  /// The lines of set A, by the index of their verse in the fixture.
  static final List<String> lines = [
    for (final v in _verses)
      v['ajuz'] == '' ? v['sadr'] as String : '${v['sadr']} ${v['ajuz']}',
  ];

  static final List<Map<String, Object?>> _verses = [
    for (final v
        in (jsonDecode(
              File('packages/arood_engine/test/fixtures/guided_set_a.json')
                  .readAsStringSync(),
            ) as Map)['verses']
            as List)
      v as Map<String, Object?>,
  ];

  static final Map<String, List<List<double>>> _rows = {
    for (final (n, v) in _verses.indexed)
      lines[n]: [
        for (final row in v['probs']! as List)
          [for (final p in row as List) (p as num).toDouble()],
      ],
  };

  /// The base text of each half of verse [n] of the fixture.
  static VerseText verse(int n) =>
      VerseText(_verses[n]['sadr']! as String, _verses[n]['ajuz']! as String);

  /// How many lines were asked for.
  int calls = 0;

  @override
  List<List<double>> classProbabilities(String line) {
    calls++;
    return _rows[line] ??
        [
          for (var i = 0; i < line.length; i++)
            [for (final _ in TashkeelClass.values) 1 / 15],
        ];
  }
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
  // A focused field scrolls its caret into view, with a short animation:
  // the button is tapped once the page is still.
  await tester.pumpAndSettle();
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

/// Puts the keyboard up, [height] points high, until the end of the test.
Future<void> openKeyboard(WidgetTester tester, {double height = 280}) async {
  tester.view.viewInsets = FakeViewPadding(
    bottom: height * tester.view.devicePixelRatio,
  );
  addTearDown(tester.view.resetViewInsets);
  await tester.pumpAndSettle();
}

/// A verse typed without marks that has no meter, however it is read: too
/// short for any.
const VerseText noMeterVerse = VerseText('من', 'لا');

/// A diacritizer that is all but sure of the marks of one marked verse: the
/// rows of its line, whatever it is asked.
class MarksDiacritizer implements Diacritizer {
  MarksDiacritizer(String sadr, String ajuz)
    : _classes = TashkeelClass.split('$sadr $ajuz').classes;

  final List<TashkeelClass> _classes;

  @override
  List<List<double>> classProbabilities(String line) => [
    for (final cls in _classes)
      [
        for (final c in TashkeelClass.values)
          c == cls ? 0.9999 : 0.0001 / (TashkeelClass.values.length - 1),
      ],
  ];
}

/// A verse typed with a bare alif that stands for a hamza (اصبحت), with
/// its true marks; the alif itself is given none, as a diacritizer does.
const VerseText bareAlifVerse = VerseText(
  'كفكف دموعك وانسحب يا عنتره',
  'فدموع عبلة اصبحت مستعمره',
);
const VerseText bareAlifMarks = VerseText(
  'كَفْكِفْ دُمُوعَكَ وَانْسَحِبْ يَا عَنْتَرَهْ',
  'فَدُمُوعُ عَبْلَةَ اصْبَحَتْ مُسْتَعْمَرَهْ',
);

/// «قفا نبك» with the marks of one word wrong (a fatha on the ب of نَبْكِ),
/// and its second half with those of another (a fatha on the ي of بَيْنَ):
/// neither scans as marked; each does with that word marked aright.
const markErrorSadr = 'قِفَا نَبَكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ';
const markErrorAjuz = 'بِسِقْطِ اللِّوَى بَيَنَ الدَّخُولِ فَحَوْمَلِ';

/// «قفا نبك» short of a word: no marks make up for it.
const wordErrorSadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى وَمَنْزِلِ';

/// A line of prose cut in two, marked in full: near no meter.
const VerseText proseVerse = VerseText(
  'ذَهَبَ الْوَلَدُ إِلَى الْمَدْرَسَةِ فِي الصَّبَاحِ',
  'وَجَلَسَ مَعَ أَصْدِقَائِهِ فِي الْفَصْلِ',
);

/// First halves of «قفا نبك», each broken another way, with what the
/// result says of it.
const List<(String, String)> breakExamples = [
  (
    'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِنَا',
    'فيه حرف متحرك زائد في «وَمَنْزِلِنَا»',
  ),
  (
    'قِفَا نَبْكِ مِنْ ذِكْرَى حَبٍ وَمَنْزِلِ',
    'ينقصه حرف متحرك في «وَمَنْزِلِ»',
  ),
  (
    'قِفَا نَبْكِ مِنْهْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ',
    'فيه ساكن زائد في «مِنْهْ»',
  ),
  ('قِفَ نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ', 'ينقصه حرف ساكن في «نَبْكِ»'),
  (
    'قِفَا نَبْكْ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ',
    'فيه ساكن في موضع متحرك في «نَبْكْ»',
  ),
  (
    'قِفَا نَبَكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ',
    'فيه متحرك في موضع ساكن في «نَبَكِ»',
  ),
];

/// «هل غادر الشعراء» short of the alif of الشعراء: its marks bent into
/// «الشُّعْرَءُ» make it scan, but the model does not find them much likelier
/// than those typed.
const VerseText shuaraaVerse = VerseText(
  'هَلْ غَادَرَ الشُّعَرَءُ مِنْ مُتَرَدَّمِ',
  'أَمْ هَلْ عَرَفْتَ الدَّارَ بَعْدَ تَوَهُّمِ',
);

/// The same verse with all its letters and a sukun on the dal of غادر: a
/// mark wrong, which the model is sure of.
const VerseText ghadarVerse = VerseText(
  'هَلْ غَادْرَ الشُّعَرَاءُ مِنْ مُتَرَدَّمِ',
  'أَمْ هَلْ عَرَفْتَ الدَّارَ بَعْدَ تَوَهُّمِ',
);

const _fixtures = 'packages/arood_engine/test/fixtures';

/// What the model makes of the letters of [shuaraaVerse] and of
/// [ghadarVerse], as the engine's fixtures keep it.
final Map<String, List<List<double>>> modelRows = () {
  List<List<double>> rows(Object? list) => [
    for (final row in list! as List)
      [for (final p in row as List) (p as num).toDouble()],
  ];
  Map<String, Object?> read(String name) =>
      jsonDecode(File('$_fixtures/$name').readAsStringSync())
          as Map<String, Object?>;
  final pinned = (read('verdict_pinned.json')['verses']! as List).single as Map;
  final setA = (read('guided_set_a.json')['verses']! as List)[45] as Map;
  return {
    suggestionLine(pinned['sadr'] as String, pinned['ajuz'] as String): rows(
      pinned['probs'],
    ),
    suggestionLine(setA['sadrText'] as String, setA['ajuzText'] as String):
        rows(setA['probs']),
  };
}();

/// A diacritizer that knows the marks of some verses: asked for the
/// letters of one of them, it is all but sure of its marks; for those of
/// [modelRows] it says what the model says; of anything else it knows
/// nothing.
class KnownMarks implements Diacritizer {
  KnownMarks(List<VerseText> verses)
    : _known = {
        for (final v in verses)
          suggestionLine(v.sadr, v.ajuz): TashkeelClass.split(
            v.ajuz.isEmpty ? v.sadr : '${v.sadr} ${v.ajuz}',
          ).classes,
      };

  /// The marks of «قفا نبك», of the prose line and of the verse short of a
  /// word, as they are written.
  KnownMarks.standard()
    : this(const [
        VerseText(qifaSadr, qifaAjuz),
        proseVerse,
        VerseText(wordErrorSadr, qifaAjuz),
      ]);

  final Map<String, List<TashkeelClass>> _known;

  @override
  List<List<double>> classProbabilities(String line) {
    final rows = modelRows[line];
    if (rows != null) return rows;
    final classes = _known[line];
    final n = TashkeelClass.values.length;
    return [
      for (var i = 0; i < line.length; i++)
        [
          for (final c in TashkeelClass.values)
            classes == null
                ? 1 / n
                : (c == classes[i] ? 0.9999 : 0.0001 / (n - 1)),
        ],
    ];
  }
}
