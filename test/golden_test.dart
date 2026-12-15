// What the screens look like, set in the fonts the app is shipped with, in
// the light and in the dark theme, on a screen of 412 by 915. The screens
// of «شطر واحد» are taken on 360 by 640 too, with the text at 1.3.
//
// The pictures are kept under test/goldens/. After a change that is meant to
// be seen, make them anew with:
//
//   flutter test --update-goldens test/golden_test.dart
@Tags(['golden'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/app.dart';
import 'package:mizan_alarood/core/router/app_router.dart';
import 'package:mizan_alarood/core/router/app_routes.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_widgets.dart';
import 'package:mizan_alarood/features/analyzer/result/analyzer_service.dart';
import 'package:mizan_alarood/features/analyzer/result/suggestion_view.dart';
import 'package:mizan_alarood/features/analyzer/result/undiacritized_view.dart';
import 'package:mizan_alarood/features/analyzer/result/verdict_views.dart';
import 'package:mizan_alarood/core/widgets/segmented_control.dart';
import 'package:mizan_alarood/features/history/history.dart';
import 'package:mizan_alarood/features/library/data/library_files.dart';
import 'package:mizan_alarood/features/library/library_providers.dart';
import 'package:mizan_alarood/features/library/ui/diwan_screen.dart';
import 'package:mizan_alarood/features/library/ui/library_screen.dart';
import 'package:mizan_alarood/features/library/ui/library_search_screen.dart';
import 'package:mizan_alarood/features/library/ui/poem_screen.dart';
import 'package:mizan_alarood/features/library/ui/sources_screen.dart';
import 'package:mizan_alarood/features/meters/meters_screen.dart';
import 'package:mizan_alarood/features/settings/settings_screen.dart';

import 'helpers.dart';

/// The screen the pictures are taken on, and how many pixels make one of its
/// points.
const Size _screen = Size(412, 915);
const double _pixelRatio = 2;

/// The font files of each family, as the pubspec names them.
const Map<String, List<String>> _fonts = {
  AppFonts.verse: [
    'assets/fonts/amiri/Amiri-Regular.ttf',
    'assets/fonts/amiri/Amiri-Bold.ttf',
  ],
  AppFonts.ui: [
    'assets/fonts/ibm_plex_sans_arabic/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/ibm_plex_sans_arabic/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/ibm_plex_sans_arabic/IBMPlexSansArabic-SemiBold.ttf',
  ],
  AppFonts.mono: [
    'assets/fonts/ibm_plex_mono/IBMPlexMono-Regular.ttf',
    'assets/fonts/ibm_plex_mono/IBMPlexMono-Medium.ttf',
  ],
};

/// The icons font of the Flutter SDK the tests run on.
File _materialIcons() {
  // flutter_tester lives in bin/cache/artifacts/engine/<platform>/.
  final fromTester = File(Platform.resolvedExecutable)
      .parent
      .parent
      .parent
      .path;
  final root = Platform.environment['FLUTTER_ROOT'];
  final candidates = [
    if (root != null) '$root/bin/cache/artifacts',
    fromTester,
  ];
  for (final artifacts in candidates) {
    final file = File('$artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (file.existsSync()) return file;
  }
  throw StateError('MaterialIcons-Regular.otf not found in $candidates');
}

Future<void> _loadFont(String family, List<File> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(
      file.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
    );
  }
  await loader.load();
}

/// Starts the app in [mode] on the screen of the pictures (or on [screen],
/// with the text at [textScale]).
Future<void> _start(
  WidgetTester tester,
  ThemeMode mode, {
  bool withHistory = false,
  Analyzer? analyzer,
  LibraryFiles? libraryFiles,
  Map<String, DownloadState>? downloads,
  Size screen = _screen,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = _pixelRatio;
  tester.view.physicalSize = screen * _pixelRatio;
  addTearDown(tester.view.reset);
  if (textScale != 1) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  // The one shadow of the design is part of the picture.
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);
  await pumpApp(
    tester,
    analyzer: analyzer,
    libraryFiles: libraryFiles,
    downloads: downloads,
    stored: {
      PreferenceKeys.themeMode: mode.name,
      if (withHistory)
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
  final context = tester.element(find.byType(InputScreen));
  expect(
    Theme.of(context).brightness,
    mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
  );
}

Future<void> _expectGolden(WidgetTester tester, String name) async {
  // A test has to leave the shadows as it found them, even when it fails.
  try {
    await expectLater(
      find.byType(MizanAlaroodApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  } finally {
    debugDisableShadows = true;
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final MapEntry(key: family, value: files) in _fonts.entries) {
      await _loadFont(family, [for (final path in files) File(path)]);
    }
    await _loadFont('MaterialIcons', [_materialIcons()]);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    final theme = mode.name;

    group(theme, () {
      testWidgets('input, empty', (tester) async {
        await _start(tester, mode);
        await _expectGolden(tester, 'input_empty_$theme');
      });

      testWidgets('result, valid, one foot tapped', (tester) async {
        await _start(tester, mode);
        await analyze(tester, qifaSadr, qifaAjuz);
        expect(find.byType(ResultView), findsOneWidget);
        await tester.tap(find.byKey(FeetSection.footKey(0, 1)));
        await tester.pumpAndSettle();
        await _expectGolden(tester, 'result_valid_$theme');
      });

      testWidgets('result, broken', (tester) async {
        await _start(tester, mode);
        await analyze(tester, brokenSadr, qifaAjuz);
        expect(find.byType(BreakCard), findsOneWidget);
        await _expectGolden(tester, 'result_broken_$theme');
      });

      testWidgets('undiacritized', (tester) async {
        await _start(tester, mode);
        await analyze(tester, 'قِفَا نَبْكِ من ذكرى حَبِيبٍ ومنزل', qifaAjuz);
        expect(find.byType(UndiacritizedView), findsOneWidget);
        await _expectGolden(tester, 'undiacritized_$theme');
      });

      Future<void> suggest(WidgetTester tester, int n) async {
        await _start(
          tester,
          mode,
          analyzer: InPlaceAnalyzer(diacritizer: FixtureDiacritizer()),
        );
        final verse = FixtureDiacritizer.verse(n);
        await analyze(tester, verse.sadr, verse.ajuz);
      }

      testWidgets('suggestion, certain', (tester) async {
        await suggest(tester, 0);
        expect(find.byType(SuggestedTashkeelView), findsOneWidget);
        await _expectGolden(tester, 'suggestion_certain_$theme');
      });

      testWidgets('suggestion, likely, first reading', (tester) async {
        await suggest(tester, 13);
        expect(find.byKey(SuggestedTashkeelView.readingSwitch), findsOneWidget);
        await _expectGolden(tester, 'suggestion_likely_1_$theme');
      });

      testWidgets('suggestion, likely, second reading', (tester) async {
        await suggest(tester, 13);
        final control = tester.widget<SegmentedControl<int>>(
          find.byKey(SuggestedTashkeelView.readingSwitch),
        );
        await tester.tap(find.text(control.segments[1].$2));
        await tester.pumpAndSettle();
        await _expectGolden(tester, 'suggestion_likely_2_$theme');
      });

      testWidgets('suggestion, none', (tester) async {
        await _start(
          tester,
          mode,
          analyzer: InPlaceAnalyzer(diacritizer: FixtureDiacritizer()),
        );
        await analyze(tester, noMeterVerse.sadr, noMeterVerse.ajuz);
        expect(find.byKey(UndiacritizedView.noMeterLine), findsOneWidget);
        await _expectGolden(tester, 'suggestion_none_$theme');
      });

      Future<void> verdict(
        WidgetTester tester,
        String sadr,
        String ajuz,
      ) async {
        await _start(
          tester,
          mode,
          analyzer: InPlaceAnalyzer(diacritizer: KnownMarks.standard()),
        );
        await analyze(tester, sadr, ajuz);
      }

      testWidgets('mark error, as typed', (tester) async {
        await verdict(tester, markErrorSadr, markErrorAjuz);
        expect(find.byType(MarkErrorView), findsOneWidget);
        await _expectGolden(tester, 'mark_error_$theme');
      });

      testWidgets('mark error, not sure', (tester) async {
        await verdict(tester, shuaraaVerse.sadr, shuaraaVerse.ajuz);
        expect(find.byKey(MarkErrorView.alternative), findsOneWidget);
        await _expectGolden(tester, 'mark_error_not_sure_$theme');
      });

      testWidgets('mark error, corrected', (tester) async {
        await verdict(tester, markErrorSadr, markErrorAjuz);
        await tester.tap(find.byKey(MarkErrorView.repairButton));
        await tester.pumpAndSettle();
        expect(find.byKey(MarkErrorView.adoptButton), findsOneWidget);
        await _expectGolden(tester, 'mark_error_corrected_$theme');
      });

      // An error in the words, each way a verse leaves its meter.
      for (final (n, name) in [
        'extra_moving',
        'missing_moving',
        'extra_sakin',
        'missing_sakin',
        'sakin_for_moving',
        'moving_for_sakin',
      ].indexed) {
        testWidgets('word error, $name', (tester) async {
          // With no model there is no repair of the marks to offer.
          await _start(tester, mode);
          final (sadr, sentence) = breakExamples[n];
          await analyze(tester, sadr, qifaAjuz);
          expect(find.byType(BreakCard), findsOneWidget);
          expect(find.textContaining(sentence), findsOneWidget);
          await _expectGolden(tester, 'word_error_${name}_$theme');
        });
      }

      testWidgets('unmetered', (tester) async {
        await verdict(tester, proseVerse.sadr, proseVerse.ajuz);
        expect(find.byType(UnmeteredView), findsOneWidget);
        await _expectGolden(tester, 'unmetered_$theme');
      });

      Future<void> go(WidgetTester tester, String location) async {
        containerOf(tester).read(routerProvider).go(location);
        await tester.pumpAndSettle();
      }

      testWidgets('library', (tester) async {
        // Two diwans downloaded: «الدواوين المنزّلة» above the core ones.
        final files = testLibraryFiles();
        for (final (n, pack) in ['0001shanfara', '0110jarirshacir'].indexed) {
          files.packs.createSync(recursive: true);
          File('assets/library/core/0001tarafaibncabd.db.gz')
              .copySync(files.packFile(pack).path);
          // Jarir the newer.
          files.packFile(pack).setLastModifiedSync(DateTime(2026, 12, 1 + n));
        }
        await _start(tester, mode, libraryFiles: files);
        await go(tester, AppRoutes.library);
        expect(find.byType(LibraryScreen), findsOneWidget);
        await _expectGolden(tester, 'library_home_$theme');
      });

      testWidgets('library, a download under way and one failed', (
        tester,
      ) async {
        await _start(
          tester,
          mode,
          downloads: const {
            '0001shanfara': DownloadRunning(0.42),
            '0001awsibnhajar': DownloadFailed(),
          },
        );
        await go(tester, AppRoutes.library);
        await tester.ensureVisible(find.text(Strings.toDownload));
        await tester.pumpAndSettle();
        await _expectGolden(tester, 'library_downloads_$theme');
      });

      for (final (name, state) in [
        ('', null),
        ('_downloading', const DownloadRunning(0.42)),
        ('_failed', const DownloadFailed()),
      ]) {
        testWidgets('diwan, its commentary${name.replaceAll('_', ' ')}', (
          tester,
        ) async {
          await _start(tester, mode, downloads: {mutanabbiCommentary: ?state});
          await go(tester, AppRoutes.diwan('0354mutanabbi'));
          expect(find.byType(DiwanScreen), findsOneWidget);
          await _expectGolden(tester, 'diwan${name}_$theme');
        });
      }

      testWidgets('diwan, its commentary on the device', (tester) async {
        final files = testLibraryFiles();
        installCommentary(files, mutanabbiCommentary, azmComments);
        await _start(tester, mode, libraryFiles: files);
        await go(tester, AppRoutes.diwan('0354mutanabbi'));
        await _expectGolden(tester, 'diwan_commentary_on_device_$theme');
      });

      testWidgets('poem', (tester) async {
        await _start(tester, mode);
        await go(tester, AppRoutes.poem('0354mutanabbi', azmPoem));
        expect(find.byType(PoemScreen), findsOneWidget);
        await _expectGolden(tester, 'poem_$theme');
      });

      for (final (name, onDevice) in [('', false), ('_commentary', true)]) {
        testWidgets(
          'verse sheet${onDevice ? ', commentary on the device' : ''}',
          (tester) async {
            final files = testLibraryFiles();
            if (onDevice) {
              installCommentary(files, mutanabbiCommentary, azmComments);
            }
            await _start(tester, mode, libraryFiles: files);
            await go(tester, AppRoutes.poem('0354mutanabbi', azmPoem));
            await tester.tap(find.byKey(PoemScreen.verseKey(azmVerses[1])));
            await tester.pumpAndSettle();
            expect(find.byType(VerseSheet), findsOneWidget);
            await _expectGolden(tester, 'verse_sheet${name}_$theme');
          },
        );
      }

      testWidgets('commentary sheet', (tester) async {
        // A commentary that quotes a verse: set as a verse, in Amiri.
        final files = testLibraryFiles();
        installCommentary(files, mutanabbiCommentary, {
          quotedVerse: quotedComment,
        }, poem: quotedPoem);
        await _start(tester, mode, libraryFiles: files);
        await go(
          tester,
          AppRoutes.poem('0354mutanabbi', quotedPoem, verse: quotedVerse),
        );
        await tester.tap(find.byKey(PoemScreen.verseKey(quotedVerse)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(VerseSheet.commentaryAction));
        await tester.pumpAndSettle();
        expect(find.byType(CommentarySheet), findsOneWidget);
        await _expectGolden(tester, 'commentary_sheet_$theme');
      });

      testWidgets('search', (tester) async {
        await _start(tester, mode);
        await go(tester, AppRoutes.librarySearch);
        await tester.enterText(find.byKey(LibrarySearchScreen.field), 'قلب');
        await tester.pump(LibrarySearchScreen.pause);
        await tester.pumpAndSettle();
        await tester.tap(find.text(Strings.withAffixes));
        await tester.pumpAndSettle();
        expect(find.byKey(LibrarySearchScreen.countLine), findsOneWidget);
        await _expectGolden(tester, 'search_$theme');
      });

      testWidgets('sources and licences', (tester) async {
        await _start(tester, mode);
        await go(tester, AppRoutes.sources);
        expect(find.byType(SourcesScreen), findsOneWidget);
        await _expectGolden(tester, 'sources_$theme');
      });

      testWidgets('meters', (tester) async {
        await _start(tester, mode);
        containerOf(tester).read(routerProvider).go(AppRoutes.meters);
        await tester.pumpAndSettle();
        expect(find.byType(MetersScreen), findsOneWidget);
        await _expectGolden(tester, 'meters_$theme');
      });

      testWidgets('meter page', (tester) async {
        await _start(tester, mode);
        containerOf(tester).read(routerProvider).go(AppRoutes.meter(1));
        await tester.pumpAndSettle();
        expect(find.byType(MeterDetailScreen), findsOneWidget);
        await _expectGolden(tester, 'meter_page_$theme');
      });

      testWidgets('settings', (tester) async {
        // With a verse in the history, the row that clears it is at work.
        await _start(tester, mode, withHistory: true);
        await tester.tap(find.byKey(InputScreen.settingsButton));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);
        await _expectGolden(tester, 'settings_$theme');
      });

      // «شطر واحد»: the control, the one field, and each kind of result,
      // on a small screen and a large one, the text at 1.3.
      for (final screen in const [Size(360, 640), Size(412, 915)]) {
        final size = '${screen.width.toInt()}x${screen.height.toInt()}';
        Future<void> half(
          WidgetTester tester,
          String text, {
          bool withModel = false,
        }) async {
          await _start(
            tester,
            mode,
            screen: screen,
            textScale: 1.3,
            analyzer: withModel
                ? InPlaceAnalyzer(diacritizer: halfMarks())
                : null,
          );
          await weighHalf(tester, text);
        }

        testWidgets('half, input, $size', (tester) async {
          await _start(tester, mode, screen: screen, textScale: 1.3);
          await tester.tap(find.byKey(InputScreen.modeSegment(InputMode.half)));
          await tester.pumpAndSettle();
          expect(find.byKey(InputScreen.halfField), findsOneWidget);
          await _expectGolden(tester, 'half_input_${size}_$theme');
        });

        testWidgets('half, sound, $size', (tester) async {
          await half(tester, halfEither);
          expect(find.byType(ResultView), findsOneWidget);
          await _expectGolden(tester, 'half_sound_${size}_$theme');
        });

        testWidgets('half, a line of مشطور الرجز, $size', (tester) async {
          await half(tester, halfLine);
          // Down to its قافية.
          await tester.scrollUntilVisible(
            find.byType(QafiyaCard),
            200,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.pumpAndSettle();
          await _expectGolden(tester, 'half_line_${size}_$theme');
        });

        testWidgets('half, mark error, $size', (tester) async {
          await half(tester, markErrorSadr, withModel: true);
          expect(find.byType(MarkErrorView), findsOneWidget);
          await _expectGolden(tester, 'half_mark_error_${size}_$theme');
        });

        testWidgets('half, word error, $size', (tester) async {
          await half(tester, brokenSadr);
          expect(find.byType(BreakCard), findsOneWidget);
          await _expectGolden(tester, 'half_word_error_${size}_$theme');
        });

        testWidgets('half, word error, tied meters, $size', (tester) async {
          await half(tester, tiedHalf);
          expect(find.textContaining(Strings.mayAlsoBe), findsOneWidget);
          await _expectGolden(tester, 'half_word_error_tied_${size}_$theme');
        });

        testWidgets('half, word error, more tied meters, $size', (
          tester,
        ) async {
          await half(tester, manyTiedHalf);
          expect(find.textContaining(Strings.andOthers), findsOneWidget);
          await _expectGolden(tester, 'half_word_error_more_${size}_$theme');
        });

        testWidgets('half, unmetered, $size', (tester) async {
          await half(tester, halfProse, withModel: true);
          expect(find.byType(UnmeteredView), findsOneWidget);
          await _expectGolden(tester, 'half_unmetered_${size}_$theme');
        });

        testWidgets('half, suggestion, $size', (tester) async {
          await half(tester, 'قفا نبك من ذكرى حبيب ومنزل', withModel: true);
          expect(find.byType(SuggestedTashkeelView), findsOneWidget);
          await _expectGolden(tester, 'half_suggestion_${size}_$theme');
        });
      }
    });
  }
}
