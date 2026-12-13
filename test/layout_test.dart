// Every screen, in the light and in the dark theme, on a small and on a
// large phone, at the normal text size and at 1.3: nothing may overflow.
import 'dart:convert';

import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/router/app_router.dart';
import 'package:mizan_alarood/core/router/app_routes.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/widgets/app_bottom_bar.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_widgets.dart';
import 'package:mizan_alarood/features/analyzer/result/analyzer_service.dart';
import 'package:mizan_alarood/core/widgets/segmented_control.dart';
import 'package:mizan_alarood/features/analyzer/result/suggestion_view.dart';
import 'package:mizan_alarood/features/analyzer/result/undiacritized_view.dart';
import 'package:mizan_alarood/features/analyzer/result/verdict_views.dart';
import 'package:mizan_alarood/features/analyzer/tashkeel/tashkeel_toolbar.dart';
import 'package:mizan_alarood/features/history/history.dart';
import 'package:mizan_alarood/features/meters/meter_mapper.dart';
import 'package:mizan_alarood/features/library/library_providers.dart';
import 'package:mizan_alarood/features/library/ui/library_screen.dart';
import 'package:mizan_alarood/features/library/ui/library_search_screen.dart';
import 'package:mizan_alarood/features/library/ui/poem_screen.dart';
import 'package:mizan_alarood/features/meters/meters_screen.dart';
import 'package:mizan_alarood/features/settings/settings_screen.dart';

import 'helpers.dart';

const _sizes = [Size(360, 640), Size(412, 915)];
const _scales = [1.0, 1.3];
const _modes = [ThemeMode.light, ThemeMode.dark];

/// What the device already keeps: the theme [mode] and a few verses.
Map<String, Object> _storedFor(ThemeMode mode) => <String, Object>{
  PreferenceKeys.themeMode: mode.name,
  PreferenceKeys.history: jsonEncode([
    const HistoryEntry(
      sadr: qifaSadr,
      ajuz: qifaAjuz,
      headline: 'الطويل',
      fits: true,
    ).toJson(),
    const HistoryEntry(
      sadr: brokenSadr,
      ajuz: qifaAjuz,
      headline: 'مكسور',
      fits: false,
    ).toJson(),
    const HistoryEntry(
      sadr: 'الْخَيْلُ وَاللَّيْلُ وَالْبَيْدَاءُ تَعْرِفُنِي',
      ajuz: 'وَالسَّيْفُ وَالرُّمْحُ وَالْقِرْطَاسُ وَالْقَلَمُ',
      headline: 'البسيط',
      fits: true,
    ).toJson(),
  ]),
};

void main() {
  for (final mode in _modes) {
    for (final size in _sizes) {
      for (final scale in _scales) {
        final where =
            '${mode.name}, ${size.width.toInt()}x${size.height.toInt()}, '
            'text x$scale';
        final dark = mode == ThemeMode.dark;

        Future<void> start(WidgetTester tester, {Analyzer? analyzer}) async {
          setScreen(tester, size);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpApp(tester, stored: _storedFor(mode), analyzer: analyzer);
          final context = tester.element(find.byType(InputScreen));
          expect(
            Theme.of(context).brightness,
            dark ? Brightness.dark : Brightness.light,
          );
          expect(context.palette, dark ? AppPalette.dark : AppPalette.light);
          expect(MediaQuery.textScalerOf(context).scale(10), 10 * scale);
        }

        /// Scrolls the screen to its end and back, so that all of it has been
        /// on screen, and fails on anything that did not fit.
        Future<void> sweep(WidgetTester tester, String screen) async {
          final scrollable = find.byType(Scrollable).last;
          for (final step in [-3000.0, 3000.0]) {
            await tester.drag(scrollable, Offset(0, step));
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull, reason: '$screen, $where');
        }

        testWidgets('input screen: $where', (tester) async {
          await start(tester);
          expect(find.text(Strings.history), findsOneWidget);
          await sweep(tester, 'input');

          // With a field in focus and the keyboard up, the toolbar is docked
          // above the keyboard and the bottom bar makes room.
          await tester.tap(find.byKey(InputScreen.sadrField));
          await tester.pumpAndSettle();
          tester.view.viewInsets = const FakeViewPadding(bottom: 280);
          await tester.pumpAndSettle();
          expect(find.byType(TashkeelToolbar), findsOneWidget);
          expect(find.byType(AppBottomBar), findsNothing);
          final toolbar = tester.getRect(find.byType(TashkeelToolbar));
          expect(toolbar.bottom, size.height - 280);
          expect(toolbar.width, size.width);
          await tester.enterText(find.byKey(InputScreen.sadrField), qifaSadr);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'typing, $where');

          tester.view.resetViewInsets();
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          expect(find.byType(AppBottomBar), findsOneWidget);

          // With no history: the empty state.
          containerOf(tester).read(historyProvider.notifier).clear();
          await tester.pumpAndSettle();
          expect(find.text(Strings.historyEmpty), findsOneWidget);
          await sweep(tester, 'input with no history');

          // An empty half, named under the card.
          await tester.enterText(find.byKey(InputScreen.sadrField), '');
          await tester.enterText(find.byKey(InputScreen.ajuzField), '');
          await tester.ensureVisible(find.byKey(InputScreen.analyzeButton));
          await tester.tap(find.byKey(InputScreen.analyzeButton));
          await tester.pumpAndSettle();
          expect(find.text(Strings.sadrMissing), findsOneWidget);
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          await sweep(tester, 'input, an empty half named');
        });

        testWidgets('result of a verse that fits: $where', (tester) async {
          await start(tester);
          // A bare word that still lets the verse fit: the banner and the
          // notes show too.
          await analyze(
            tester,
            'انَا الَّذِي نَظَرَ الْأَعْمَى إِلَى أَدَبِي',
            'وَأَسْمَعَتْ كَلِمَاتِي مَنْ بِهِ صَمَمُ',
          );
          expect(find.byType(ResultScreen), findsOneWidget);
          expect(find.byType(MissingBanner), findsOneWidget);
          expect(find.byType(FootCell), findsNWidgets(8));
          await sweep(tester, 'result');

          await tester.ensureVisible(find.byType(Switch));
          await tester.tap(find.byType(Switch));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text(Strings.notes));
          await tester.tap(find.text(Strings.notes));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.byKey(FeetSection.footKey(1, 2)));
          await tester.tap(find.byKey(FeetSection.footKey(1, 2)));
          await tester.pumpAndSettle();
          await sweep(tester, 'result, everything open');

          // The verses with the most on their result: the longest feet, the
          // most changes, every row of the قافية.
          for (final verse in engine.sampleVerses) {
            await goBack(tester);
            await analyze(tester, verse.sadr, verse.ajuz);
            expect(find.byType(ResultView), findsOneWidget, reason: verse.sadr);
            await sweep(tester, 'result of ${verse.sadr}');
          }
        });

        testWidgets('result of a broken verse: $where', (tester) async {
          await start(tester);
          await analyze(tester, brokenSadr, qifaAjuz);
          expect(find.text(Strings.brokenVerse), findsOneWidget);
          expect(find.byType(BreakCard), findsOneWidget);
          await sweep(tester, 'broken result');
          await tester.ensureVisible(find.byKey(FeetSection.footKey(0, 2)));
          await tester.tap(find.byKey(FeetSection.footKey(0, 2)));
          await tester.pumpAndSettle();
          await sweep(tester, 'broken result, the broken foot tapped');

          // A verse with four feet a half, the longest names and an
          // unsettled rawi, broken in both halves.
          await goBack(tester);
          await analyze(
            tester,
            'أَنَا الَّذِي نَظَرَ الْأَعْمَى إِلَى أَدَبِي',
            'وَأَسْمَعَتْ كَلِمَاتِي يَا قَلْبِي',
          );
          await sweep(tester, 'second broken result');
        });

        testWidgets('a verse without its tashkeel: $where', (tester) async {
          await start(tester);
          await analyze(
            tester,
            'قفا نبك من ذكرى حبيب ومنزل',
            'بسقط اللوى بين الدخول فحومل',
          );
          expect(find.byType(UndiacritizedView), findsOneWidget);
          expect(
            tester.takeException(),
            isNull,
            reason: 'undiacritized, $where',
          );
          // Both actions stay on screen, whatever the size of the text.
          for (final key in [
            UndiacritizedView.completeButton,
            UndiacritizedView.whyButton,
          ]) {
            final rect = tester.getRect(find.byKey(key));
            expect(rect.bottom, lessThanOrEqualTo(size.height), reason: where);
            expect(rect.top, greaterThan(0), reason: where);
          }
          await sweep(tester, 'undiacritized');

          await tester.tap(find.byKey(UndiacritizedView.whyButton));
          await tester.pumpAndSettle();
          expect(find.text(Strings.whyTashkeelAnswer.last), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'sheet, $where');
        });

        testWidgets('a suggested tashkeel: $where', (tester) async {
          await start(
            tester,
            analyzer: InPlaceAnalyzer(diacritizer: FixtureDiacritizer()),
          );
          Future<void> actionsOnScreen() async {
            for (final key in [
              SuggestedTashkeelView.adoptButton,
              SuggestedTashkeelView.markMyselfButton,
            ]) {
              final rect = tester.getRect(find.byKey(key));
              expect(
                rect.bottom,
                lessThanOrEqualTo(size.height),
                reason: where,
              );
              expect(rect.top, greaterThan(0), reason: where);
            }
          }

          // Certain.
          final certain = FixtureDiacritizer.verse(0);
          await analyze(tester, certain.sadr, certain.ajuz);
          expect(find.byType(SuggestedTashkeelView), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'certain, $where');
          await actionsOnScreen();
          await sweep(tester, 'certain suggestion');
          await goBack(tester);

          // Likely, each of its two readings.
          final likely = FixtureDiacritizer.verse(13);
          await analyze(tester, likely.sadr, likely.ajuz);
          expect(
            find.byKey(SuggestedTashkeelView.readingSwitch),
            findsOneWidget,
          );
          await actionsOnScreen();
          await sweep(tester, 'likely suggestion');
          final control = tester.widget<SegmentedControl<int>>(
            find.byKey(SuggestedTashkeelView.readingSwitch),
          );
          await tester.ensureVisible(
            find.byKey(SuggestedTashkeelView.readingSwitch),
          );
          await tester.tap(find.text(control.segments[1].$2).last);
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<SegmentedControl<int>>(
                  find.byKey(SuggestedTashkeelView.readingSwitch),
                )
                .selected,
            1,
          );
          await sweep(tester, 'likely suggestion, second reading');
          await goBack(tester);

          // None.
          const none = noMeterVerse;
          await analyze(tester, none.sadr, none.ajuz);
          expect(find.byKey(UndiacritizedView.noMeterLine), findsOneWidget);
          await sweep(tester, 'no suggestion');
        });

        testWidgets('the verdicts on a marked verse: $where', (tester) async {
          await start(
            tester,
            analyzer: InPlaceAnalyzer(diacritizer: KnownMarks.standard()),
          );
          Future<void> onScreen(List<Key> keys) async {
            for (final key in keys) {
              final rect = tester.getRect(find.byKey(key));
              expect(
                rect.bottom,
                lessThanOrEqualTo(size.height),
                reason: where,
              );
              expect(rect.top, greaterThan(0), reason: where);
            }
          }

          // An error in the marks of two words, before and after the
          // correction.
          await analyze(tester, markErrorSadr, markErrorAjuz);
          expect(find.byType(MarkErrorView), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'marks, $where');
          await onScreen([MarkErrorView.repairButton]);
          await sweep(tester, 'mark error');
          await tester.tap(find.byKey(MarkErrorView.repairButton));
          await tester.pumpAndSettle();
          await onScreen([MarkErrorView.adoptButton, MarkErrorView.undoButton]);
          await sweep(tester, 'mark error, corrected');
          await goBack(tester);

          // A repair the model is not sure of, with the other explanation.
          await analyze(tester, shuaraaVerse.sadr, shuaraaVerse.ajuz);
          expect(find.byKey(MarkErrorView.alternative), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'not sure, $where');
          await onScreen([MarkErrorView.repairButton]);
          await sweep(tester, 'mark error, not sure');
          await goBack(tester);

          // An error in the words.
          await analyze(tester, wordErrorSadr, qifaAjuz);
          expect(find.byType(ResultView), findsOneWidget);
          expect(find.byType(BreakCard), findsOneWidget);
          await sweep(tester, 'word error');
          await goBack(tester);

          // No meter at all.
          await analyze(tester, proseVerse.sadr, proseVerse.ajuz);
          expect(find.byType(UnmeteredView), findsOneWidget);
          await onScreen([UnmeteredView.metersLink]);
          await sweep(tester, 'unmetered');
        });

        testWidgets('the library: $where', (tester) async {
          setScreen(tester, size);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final files = testLibraryFiles();
          await pumpApp(
            tester,
            stored: _storedFor(mode),
            libraryFiles: files,
            // One download under way, one failed, and the commentary of
            // al-Mutanabbi under way.
            downloads: const {
              '0001shanfara': DownloadRunning(0.42),
              '0001awsibnhajar': DownloadFailed(),
              mutanabbiCommentary: DownloadRunning(0.42),
            },
          );
          final router = containerOf(tester).read(routerProvider);

          /// Scrolls the screen on top to its end and back.
          Future<void> sweepScreen(String screen) async {
            final vertical = find.byWidgetPredicate(
              (w) =>
                  w is Scrollable &&
                  axisDirectionToAxis(w.axisDirection) == Axis.vertical,
            );
            final scrollable = vertical.last;
            for (final step in [-30000.0, 30000.0]) {
              await tester.drag(scrollable, Offset(0, step));
              await tester.pumpAndSettle();
            }
            expect(tester.takeException(), isNull, reason: '$screen, $where');
          }

          router.go(AppRoutes.library);
          await tester.pumpAndSettle();
          expect(find.byType(LibraryScreen), findsOneWidget);
          await sweepScreen('library');
          await tester.ensureVisible(find.byKey(LibraryScreen.showAllLink));
          await tester.tap(find.byKey(LibraryScreen.showAllLink));
          await tester.pumpAndSettle();
          await sweepScreen('library, all on the device');

          // A diwan, its commentary downloading.
          router.go(AppRoutes.diwan('0354mutanabbi'));
          await tester.pumpAndSettle();
          await sweepScreen('diwan');

          // A poem, a verse, its commentary.
          installCommentary(files, mutanabbiCommentary, azmComments);
          containerOf(tester).read(packsOnDeviceProvider.notifier).refresh();
          router.go(AppRoutes.poem('0354mutanabbi', azmPoem));
          await tester.pumpAndSettle();
          await sweepScreen('poem');
          await tester.ensureVisible(
            find.byKey(PoemScreen.verseKey(azmVerses[0])),
          );
          await tester.tap(find.byKey(PoemScreen.verseKey(azmVerses[0])));
          await tester.pumpAndSettle();
          expect(find.byType(VerseSheet), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'verse sheet, $where');
          await tester.tap(find.byKey(VerseSheet.commentaryAction));
          await tester.pumpAndSettle();
          expect(find.byType(CommentarySheet), findsOneWidget);
          expect(
            tester.takeException(),
            isNull,
            reason: 'commentary sheet, $where',
          );
          await tester.tap(find.byKey(CommentarySheet.closeButton));
          await tester.pumpAndSettle();

          // The diwan with its commentary on the device.
          router.go(AppRoutes.diwan('0354mutanabbi'));
          await tester.pumpAndSettle();
          await sweepScreen('diwan, commentary on the device');

          // The search, with results.
          router.go(AppRoutes.librarySearch);
          await tester.pumpAndSettle();
          await tester.enterText(find.byKey(LibrarySearchScreen.field), 'قلب');
          await tester.pump(LibrarySearchScreen.pause);
          await tester.pumpAndSettle();
          expect(find.byKey(LibrarySearchScreen.countLine), findsOneWidget);
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          await sweepScreen('search');

          // The sources and licences.
          router.go(AppRoutes.sources);
          await tester.pumpAndSettle();
          await sweepScreen('sources');
        });

        testWidgets('meters: $where', (tester) async {
          await start(tester);
          final router = containerOf(tester).read(routerProvider);
          router.go(AppRoutes.meters);
          await tester.pumpAndSettle();
          expect(find.byType(MetersScreen), findsOneWidget);
          await sweep(tester, 'meters');

          // A search with the keyboard up, then one that finds nothing.
          await tester.enterText(find.byType(TextField), 'مستفعلن');
          tester.view.viewInsets = const FakeViewPadding(bottom: 280);
          await tester.pumpAndSettle();
          expect(find.byType(AppBottomBar), findsNothing);
          await sweep(tester, 'meters, searching');
          await tester.enterText(find.byType(TextField), 'ليس بحراً');
          await tester.pumpAndSettle();
          expect(find.text(Strings.noMeterFound), findsOneWidget);
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'no meter, $where');

          // Every page and every form of it: الكامل and الرجز have the most.
          for (final meter in containerOf(tester).read(metersProvider)) {
            router.go(AppRoutes.meter(meter.number));
            await tester.pumpAndSettle();
            expect(find.byType(MeterDetailScreen), findsOneWidget);
            await sweep(tester, 'meter ${meter.name}');
            for (final form in meter.forms.skip(1)) {
              await tester.ensureVisible(find.text(form.name));
              await tester.tap(find.text(form.name));
              await tester.pumpAndSettle();
              await sweep(tester, 'meter ${meter.name} ${form.name}');
            }
          }
        });

        testWidgets('settings: $where', (tester) async {
          await start(tester);
          await tester.tap(find.byKey(InputScreen.settingsButton));
          await tester.pumpAndSettle();
          expect(find.byType(SettingsScreen), findsOneWidget);
          await sweep(tester, 'settings');

          await tester.tap(find.byKey(SettingsScreen.clearHistoryTile));
          await tester.pumpAndSettle();
          expect(find.text(Strings.clearHistoryQuestion), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'dialog, $where');
          await tester.tap(find.text(Strings.cancel));
          await tester.pumpAndSettle();

          await tester.ensureVisible(find.byKey(SettingsScreen.privacyTile));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(SettingsScreen.privacyTile));
          await tester.pumpAndSettle();
          expect(find.byType(PrivacyScreen), findsOneWidget);
          await sweep(tester, 'privacy');
        });
      }
    }
  }
}
