// Nothing may sit under the system navigation bar: with 48 pixels kept by
// the system at the bottom of the screen, the content of every screen ends
// above them, with its padding under it, and what is under the system
// buttons is painted by the app: the surface of the bottom bar, or a strip of
// the background.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/router/app_router.dart';
import 'package:mizan_alarood/core/router/app_routes.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/widgets/app_bottom_bar.dart';
import 'package:mizan_alarood/core/widgets/page_scroll.dart';
import 'package:mizan_alarood/core/widgets/system_inset_strip.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/analyzer_service.dart';
import 'package:mizan_alarood/features/analyzer/result/suggestion_view.dart';
import 'package:mizan_alarood/features/analyzer/result/undiacritized_view.dart';
import 'package:mizan_alarood/features/analyzer/result/verdict_views.dart';
import 'package:mizan_alarood/features/analyzer/tashkeel/tashkeel_toolbar.dart';
import 'package:mizan_alarood/features/history/history.dart';
import 'package:mizan_alarood/features/library/ui/diwan_screen.dart';
import 'package:mizan_alarood/features/library/ui/library_screen.dart';
import 'package:mizan_alarood/features/library/ui/library_search_screen.dart';
import 'package:mizan_alarood/features/library/ui/poem_screen.dart';
import 'package:mizan_alarood/features/library/ui/sources_screen.dart';
import 'package:mizan_alarood/features/meters/meters_screen.dart';
import 'package:mizan_alarood/features/settings/settings_screen.dart';

import 'helpers.dart';

const _size = Size(412, 915);

/// What the system keeps for itself at the bottom of the screen.
const double _inset = 48;

/// The line nothing may cross.
final double _limit = _size.height - _inset;

final _history = <String, Object>{
  PreferenceKeys.history: jsonEncode([
    for (var n = 1; n <= 20; n++)
      HistoryEntry(
        sadr: '$qifaSadr $n',
        ajuz: qifaAjuz,
        headline: 'الطويل',
        fits: true,
      ).toJson(),
  ]),
};

Future<void> start(
  WidgetTester tester, {
  Map<String, Object> stored = const {},
  ThemeMode mode = ThemeMode.light,
  Analyzer? analyzer,
}) async {
  setScreen(tester, _size);
  tester.view.padding = const FakeViewPadding(bottom: _inset);
  tester.view.viewPadding = const FakeViewPadding(bottom: _inset);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
  await pumpApp(
    tester,
    stored: {PreferenceKeys.themeMode: mode.name, ...stored},
    analyzer: analyzer,
  );
}

/// The scroll view of the screen on top.
Finder scrollView() => find
    .descendant(
      of: find.byType(PageScroll).last,
      matching: find.byType(SingleChildScrollView),
    )
    .first;

/// Scrolls the screen on top to its end and checks where its content ends.
///
/// The scroll view pads its content at the bottom by [padding]; once at its
/// end, the content stops that far above the bottom of the view, and the
/// view itself stops at [viewBottom].
Future<void> expectContentAboveInset(
  WidgetTester tester, {
  required double padding,
  required double viewBottom,
}) async {
  final view = scrollView();
  final scroll = tester.widget<SingleChildScrollView>(view);
  final resolved = scroll.padding!.resolve(TextDirection.rtl);
  expect(resolved.bottom, padding, reason: 'the padding under the content');

  final position = tester
      .state<ScrollableState>(
        find.descendant(of: view, matching: find.byType(Scrollable)).first,
      )
      .position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();

  expect(tester.getRect(view).bottom, viewBottom, reason: 'the scroll view');
  // The content is the column right inside the scroll view.
  final content = tester.getRect(
    find.descendant(of: view, matching: find.byType(Column)).first,
  );
  expect(
    content.bottom,
    lessThanOrEqualTo(viewBottom - padding + 0.01),
    reason: 'the last of the content',
  );
  expect(
    content.bottom,
    lessThanOrEqualTo(_limit - AppSpacing.section + 0.01),
    reason: 'nothing under the system bar',
  );
  // The last of the content is on screen: all of it, when it fits.
  final column = tester.widget<Column>(
    find.descendant(of: view, matching: find.byType(Column)).first,
  );
  final last = tester.getRect(find.byWidget(column.children.last));
  final shown = tester.getRect(view);
  expect(last.bottom, lessThanOrEqualTo(_limit), reason: 'the last child');
  expect(last.bottom, greaterThan(shown.top), reason: 'the last child');
  if (last.height <= shown.height) {
    expect(last.top, greaterThanOrEqualTo(shown.top), reason: 'the last child');
  }
}

/// The strip under a screen with no bottom bar: as high as the inset, as
/// wide as the screen, in the background color.
void expectStrip(WidgetTester tester, AppPalette palette) {
  final strip = find.byKey(SystemInsetStrip.stripKey).last;
  expect(
    tester.getRect(strip),
    Rect.fromLTRB(0, _limit, _size.width, _size.height),
  );
  final fill = tester.widget<ColoredBox>(
    find.descendant(of: strip, matching: find.byType(ColoredBox)),
  );
  expect(fill.color, palette.bg);
}

/// A screen with no bottom bar: a strip of the background covers the inset,
/// and the scroll view ends on it, its content padded by 24.
Future<void> expectFullScreen(
  WidgetTester tester, {
  AppPalette palette = AppPalette.light,
}) async {
  expect(find.byType(AppBottomBar), findsNothing);
  expectStrip(tester, palette);
  await expectContentAboveInset(
    tester,
    padding: AppSpacing.section,
    viewBottom: _limit,
  );
  // At the end of the scroll the strip is still there, over the inset.
  expectStrip(tester, palette);
}

/// A screen above the bottom bar: the bar keeps the inset, and the content
/// ends 24 above the bar.
Future<void> expectAboveBottomBar(WidgetTester tester) async {
  final bar = tester.getRect(find.byType(AppBottomBar));
  expect(bar.bottom, _size.height);
  expect(bar.height, AppSizes.bottomBar + _inset);
  // The surface of the bar runs on under the system buttons.
  final surface = find
      .descendant(
        of: find.byType(AppBottomBar),
        matching: find.byType(Material),
      )
      .first;
  expect(tester.getRect(surface), bar);
  expect(tester.widget<Material>(surface).color, AppPalette.light.surface);
  // What can be tapped on the bar is above the inset.
  for (final index in [0, 1, 2]) {
    expect(
      tester.getRect(find.byKey(AppBottomBar.itemKey(index))).bottom,
      _limit,
    );
  }
  await expectContentAboveInset(
    tester,
    padding: AppSpacing.section,
    viewBottom: bar.top,
  );
}

/// A library screen above the bottom bar, scrolled to its end: [last]
/// ends 24 above the bar, and nothing is under it.
Future<void> expectEndAboveBar(WidgetTester tester, Finder last) async {
  final bar = tester.getRect(find.byType(AppBottomBar));
  expect(bar.height, AppSizes.bottomBar + _inset);
  final vertical = find.byWidgetPredicate(
    (w) =>
        w is Scrollable &&
        axisDirectionToAxis(w.axisDirection) == Axis.vertical,
  );
  await tester.scrollUntilVisible(
    last,
    600,
    scrollable: vertical.last,
    maxScrolls: 400,
  );
  final position = tester.state<ScrollableState>(vertical.last).position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();
  final end = tester.getRect(last).bottom;
  expect(end, lessThanOrEqualTo(bar.top - AppSpacing.section + 0.01));
  expect(end, lessThanOrEqualTo(_limit));
}

void main() {
  test('the padding under the content is 24', () {
    expect(AppSpacing.section, 24);
  });

  group('above the bottom bar', () {
    testWidgets('الميزان, with nothing weighed yet', (tester) async {
      await start(tester);
      expect(find.byType(InputScreen), findsOneWidget);
      await expectAboveBottomBar(tester);
    });

    testWidgets('الميزان, with a full history', (tester) async {
      await start(tester, stored: _history);
      await expectAboveBottomBar(tester);
    });

    testWidgets('البحور', (tester) async {
      await start(tester);
      containerOf(tester).read(routerProvider).go(AppRoutes.meters);
      await tester.pumpAndSettle();
      expect(find.byType(MetersScreen), findsOneWidget);
      await expectAboveBottomBar(tester);
    });

    testWidgets('صفحة البحر', (tester) async {
      await start(tester);
      // الكامل has the most on its page.
      containerOf(tester).read(routerProvider).go(AppRoutes.meter(5));
      await tester.pumpAndSettle();
      expect(find.byType(MeterDetailScreen), findsOneWidget);
      await expectAboveBottomBar(tester);
      // The page is in البحور: the bar covers the inset, its strip is empty.
      expect(tester.getSize(find.byKey(SystemInsetStrip.stripKey)).height, 0);
    });
  });

  group('the library', () {
    testWidgets('its home, above the bottom bar', (tester) async {
      await start(tester);
      containerOf(tester).read(routerProvider).go(AppRoutes.library);
      await tester.pumpAndSettle();
      expect(find.byType(LibraryScreen), findsOneWidget);
      await expectAboveBottomBar(tester);
    });

    testWidgets('a diwan: its last poem ends above the bar', (tester) async {
      await start(tester);
      containerOf(tester)
          .read(routerProvider)
          .go(AppRoutes.diwan('0001camribnkulthum'));
      await tester.pumpAndSettle();
      expect(find.byType(DiwanScreen), findsOneWidget);
      await expectEndAboveBar(tester, find.byKey(DiwanScreen.poemRow(1)));
    });

    testWidgets('a poem: its source ends above the bar', (tester) async {
      await start(tester);
      containerOf(tester)
          .read(routerProvider)
          .go(AppRoutes.poem('0354mutanabbi', azmPoem));
      await tester.pumpAndSettle();
      expect(find.byType(PoemScreen), findsOneWidget);
      await expectEndAboveBar(tester, find.byKey(PoemScreen.sourceCard));
    });

    testWidgets('the search: its last line ends above the bar', (tester) async {
      await start(tester);
      containerOf(tester).read(routerProvider).go(AppRoutes.librarySearch);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(LibrarySearchScreen.field), 'العزائم');
      await tester.pump(LibrarySearchScreen.pause);
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await expectEndAboveBar(tester, find.byKey(LibrarySearchScreen.endLine));
    });

    testWidgets('a verse sheet keeps its last action above the inset', (
      tester,
    ) async {
      await start(tester);
      containerOf(tester)
          .read(routerProvider)
          .go(AppRoutes.poem('0354mutanabbi', azmPoem));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PoemScreen.verseKey(azmVerses[0])));
      await tester.pumpAndSettle();
      final share = tester.getRect(find.byKey(VerseSheet.shareAction));
      expect(share.bottom, lessThanOrEqualTo(_limit));
    });

    testWidgets('the commentary sheet keeps its buttons above the inset', (
      tester,
    ) async {
      final files = testLibraryFiles();
      installCommentary(files, mutanabbiCommentary, azmComments);
      setScreen(tester, _size);
      tester.view.padding = const FakeViewPadding(bottom: _inset);
      tester.view.viewPadding = const FakeViewPadding(bottom: _inset);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await pumpApp(tester, libraryFiles: files);
      containerOf(tester)
          .read(routerProvider)
          .go(AppRoutes.poem('0354mutanabbi', azmPoem));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PoemScreen.verseKey(azmVerses[0])));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(VerseSheet.commentaryAction));
      await tester.pumpAndSettle();
      final next = tester.getRect(find.byKey(CommentarySheet.nextButton));
      expect(next.bottom, lessThanOrEqualTo(_limit - AppSpacing.x16 + 0.01));
    });

    testWidgets('المصادر والتراخيص fills the screen', (tester) async {
      await start(tester);
      containerOf(tester).read(routerProvider).push(AppRoutes.sources);
      await tester.pumpAndSettle();
      expect(find.byType(SourcesScreen), findsOneWidget);
      await expectFullScreen(tester);
    });
  });

  group('filling the screen', () {
    testWidgets('النتيجة of a verse that fits', (tester) async {
      await start(tester);
      await analyze(tester, qifaSadr, qifaAjuz);
      expect(find.byType(ResultView), findsOneWidget);
      await expectFullScreen(tester);
    });

    testWidgets('النتيجة of a broken verse', (tester) async {
      await start(tester);
      await analyze(tester, brokenSadr, qifaAjuz);
      expect(find.text(Strings.brokenVerse), findsOneWidget);
      await expectFullScreen(tester);
    });

    testWidgets('النتيجة in the dark theme', (tester) async {
      await start(tester, mode: ThemeMode.dark);
      await analyze(tester, qifaSadr, qifaAjuz);
      await expectFullScreen(tester, palette: AppPalette.dark);
    });

    testWidgets('a meter page opened on its own', (tester) async {
      await start(tester);
      final context = tester.element(find.byType(InputScreen));
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => const MeterDetailScreen(number: 5),
        ),
      );
      await tester.pumpAndSettle();
      await expectFullScreen(tester);
    });

    testWidgets('الإعدادات', (tester) async {
      await start(tester);
      await tester.tap(find.byKey(InputScreen.settingsButton));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      await expectFullScreen(tester);
    });

    testWidgets('سياسة الخصوصية', (tester) async {
      await start(tester);
      containerOf(tester).read(routerProvider).go(AppRoutes.privacy);
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyScreen), findsOneWidget);
      await expectFullScreen(tester);
    });
  });

  group('a suggested tashkeel', () {
    for (final (name, n) in [('certain', 0), ('likely', 13)]) {
      Future<void> open(WidgetTester tester) async {
        await start(
          tester,
          analyzer: InPlaceAnalyzer(diacritizer: FixtureDiacritizer()),
        );
        final verse = FixtureDiacritizer.verse(n);
        await analyze(tester, verse.sadr, verse.ajuz);
        expect(find.byType(SuggestedTashkeelView), findsOneWidget);
      }

      testWidgets('$name: its two actions stand above the inset', (
        tester,
      ) async {
        await open(tester);
        expectStrip(tester, AppPalette.light);
        final actions = tester.getRect(
          find.byKey(SuggestedTashkeelView.actions),
        );
        expect(actions.bottom, _limit);
        final mine = tester.getRect(
          find.byKey(SuggestedTashkeelView.markMyselfButton),
        );
        final adopt = tester.getRect(
          find.byKey(SuggestedTashkeelView.adoptButton),
        );
        expect(mine.bottom, lessThanOrEqualTo(_limit));
        expect(adopt.bottom, lessThan(mine.top + 0.01));
        expect(_size.height - mine.bottom, AppSpacing.stack + _inset);
      });

      testWidgets('$name: its content ends above its actions', (tester) async {
        await open(tester);
        final actions = tester.getRect(
          find.byKey(SuggestedTashkeelView.actions),
        );
        await expectContentAboveInset(
          tester,
          padding: AppSpacing.section,
          viewBottom: actions.top,
        );
      });
    }
  });

  group('an error in the marks', () {
    Future<void> open(WidgetTester tester, {required bool corrected}) async {
      await start(
        tester,
        analyzer: InPlaceAnalyzer(diacritizer: KnownMarks.standard()),
      );
      await analyze(tester, markErrorSadr, qifaAjuz);
      expect(find.byType(MarkErrorView), findsOneWidget);
      if (corrected) {
        await tester.tap(find.byKey(MarkErrorView.repairButton));
        await tester.pumpAndSettle();
      }
    }

    testWidgets('its one action stands above the inset', (tester) async {
      await open(tester, corrected: false);
      expectStrip(tester, AppPalette.light);
      final actions = tester.getRect(find.byKey(MarkErrorView.actions));
      expect(actions.bottom, _limit);
      final repair = tester.getRect(find.byKey(MarkErrorView.repairButton));
      expect(_size.height - repair.bottom, AppSpacing.stack + _inset);
    });

    testWidgets('corrected: its two actions stand above the inset, and its '
        'content above them', (tester) async {
      await open(tester, corrected: true);
      final actions = tester.getRect(find.byKey(MarkErrorView.actions));
      expect(actions.bottom, _limit);
      final undo = tester.getRect(find.byKey(MarkErrorView.undoButton));
      final adopt = tester.getRect(find.byKey(MarkErrorView.adoptButton));
      expect(adopt.bottom, lessThan(undo.top + 0.01));
      expect(_size.height - undo.bottom, AppSpacing.stack + _inset);
      await expectContentAboveInset(
        tester,
        padding: AppSpacing.section,
        viewBottom: actions.top,
      );
    });
  });

  group('a repair not sure of', () {
    testWidgets('the other explanation ends above the actions', (tester) async {
      await start(
        tester,
        analyzer: InPlaceAnalyzer(diacritizer: KnownMarks.standard()),
      );
      await analyze(tester, shuaraaVerse.sadr, shuaraaVerse.ajuz);
      expect(find.byKey(MarkErrorView.alternative), findsOneWidget);
      final actions = tester.getRect(find.byKey(MarkErrorView.actions));
      expect(actions.bottom, _limit);
      final repair = tester.getRect(find.byKey(MarkErrorView.repairButton));
      expect(_size.height - repair.bottom, AppSpacing.stack + _inset);
      await expectContentAboveInset(
        tester,
        padding: AppSpacing.section,
        viewBottom: actions.top,
      );
    });
  });

  group('a verse near no meter', () {
    testWidgets('its content ends above the inset', (tester) async {
      await start(
        tester,
        analyzer: InPlaceAnalyzer(diacritizer: KnownMarks.standard()),
      );
      await analyze(tester, proseVerse.sadr, proseVerse.ajuz);
      expect(find.byType(UnmeteredView), findsOneWidget);
      await expectFullScreen(tester);
    });
  });

  group('a verse without its tashkeel', () {
    Future<void> open(WidgetTester tester) async {
      await start(tester);
      await analyze(tester, 'قفا نبك من ذكرى حبيب ومنزل', qifaAjuz);
      expect(find.byType(UndiacritizedView), findsOneWidget);
    }

    testWidgets('its two actions stand above the inset', (tester) async {
      await open(tester);
      expectStrip(tester, AppPalette.light);
      final actions = tester.getRect(find.byKey(UndiacritizedView.actions));
      expect(actions.bottom, _limit);
      final why = tester.getRect(find.byKey(UndiacritizedView.whyButton));
      final complete = tester.getRect(
        find.byKey(UndiacritizedView.completeButton),
      );
      expect(why.bottom, lessThanOrEqualTo(_limit));
      expect(complete.bottom, lessThan(why.top + 0.01));
      // What is under them is the padding and the inset, nothing else.
      expect(_size.height - why.bottom, AppSpacing.stack + _inset);
    });

    testWidgets('its content ends above its actions', (tester) async {
      await open(tester);
      final actions = tester.getRect(find.byKey(UndiacritizedView.actions));
      await expectContentAboveInset(
        tester,
        padding: AppSpacing.section,
        viewBottom: actions.top,
      );
    });

    testWidgets('the sheet that explains keeps clear of the inset', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byKey(UndiacritizedView.whyButton));
      await tester.pumpAndSettle();
      final last = tester.getRect(find.text(Strings.whyTashkeelAnswer.last));
      expect(last.bottom, lessThanOrEqualTo(_limit - AppSpacing.section));
    });
  });

  group('with the keyboard up', () {
    testWidgets('the tashkeel bar is docked on the keyboard, the bottom bar '
        'gone', (tester) async {
      await start(tester);
      await tester.tap(find.byKey(InputScreen.sadrField));
      await tester.pumpAndSettle();
      // The keyboard covers the system bar: the inset is its own now.
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      tester.view.padding = FakeViewPadding.zero;
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      expect(find.byType(AppBottomBar), findsNothing);
      final toolbar = tester.getRect(find.byType(TashkeelToolbar));
      expect(toolbar.bottom, _size.height - 300);
      expect(toolbar.height, AppSizes.tashkeelKey);
      expect(toolbar.width, _size.width);
      expect(tester.getRect(scrollView()).bottom, toolbar.top);
    });
  });

  group('the system bars', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      final icons = mode == ThemeMode.dark ? Brightness.light : Brightness.dark;

      testWidgets('${mode.name}: transparent, no scrim, icons that read', (
        tester,
      ) async {
        void expectStyle(String where) {
          final style = SystemChrome.latestStyle!;
          expect(style.systemNavigationBarColor!.a, 0, reason: where);
          expect(style.systemNavigationBarDividerColor!.a, 0, reason: where);
          expect(style.systemNavigationBarContrastEnforced, isFalse);
          expect(style.systemNavigationBarIconBrightness, icons, reason: where);
          expect(style.statusBarColor!.a, 0, reason: where);
          expect(style.statusBarIconBrightness, icons, reason: where);
          expect(style.systemStatusBarContrastEnforced, isFalse);
        }

        await start(tester, mode: mode);
        await tester.pump();
        expectStyle('الميزان');

        await analyze(tester, qifaSadr, qifaAjuz);
        await tester.pump();
        expectStyle('النتيجة');

        await goBack(tester);
        await tester.tap(find.byKey(InputScreen.settingsButton));
        await tester.pumpAndSettle();
        expectStyle('الإعدادات');
      });
    }

    test('the style of each theme', () {
      final light = AppTheme.systemBarsFor(Brightness.light);
      final dark = AppTheme.systemBarsFor(Brightness.dark);
      expect(light.systemNavigationBarIconBrightness, Brightness.dark);
      expect(dark.systemNavigationBarIconBrightness, Brightness.light);
      for (final style in [light, dark]) {
        expect(style.systemNavigationBarContrastEnforced, isFalse);
        expect(style.systemNavigationBarColor, const Color(0x00000000));
      }
      // The bar of the license page wears the same.
      expect(AppTheme.light.appBarTheme.systemOverlayStyle, light);
      expect(AppTheme.dark.appBarTheme.systemOverlayStyle, dark);
    });

    testWidgets('the app draws behind them', (tester) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await AppTheme.drawBehindSystemBars();
      expect(
        calls.where(
          (call) => call.method == 'SystemChrome.setEnabledSystemUIMode',
        ),
        [
          isA<MethodCall>().having(
            (call) => call.arguments,
            'mode',
            'SystemUiMode.edgeToEdge',
          ),
        ],
      );
    });
  });
}
