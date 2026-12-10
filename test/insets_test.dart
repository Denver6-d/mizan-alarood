// Nothing may sit under the system navigation bar: with 48 pixels kept by
// the system at the bottom of the screen, the content of every screen ends
// above them, with its padding under it.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/router/app_router.dart';
import 'package:mizan_alarood/core/router/app_routes.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/widgets/app_bottom_bar.dart';
import 'package:mizan_alarood/core/widgets/page_scroll.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/undiacritized_view.dart';
import 'package:mizan_alarood/features/analyzer/tashkeel/tashkeel_toolbar.dart';
import 'package:mizan_alarood/features/history/history.dart';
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
}) async {
  setScreen(tester, _size);
  tester.view.padding = const FakeViewPadding(bottom: _inset);
  tester.view.viewPadding = const FakeViewPadding(bottom: _inset);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
  await pumpApp(tester, stored: stored);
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
}

/// A screen with no bottom bar keeps the inset itself: its scroll view runs
/// to the bottom of the screen and pads its content by 24 and the inset.
Future<void> expectFullScreen(WidgetTester tester) async {
  expect(find.byType(AppBottomBar), findsNothing);
  await expectContentAboveInset(
    tester,
    padding: AppSpacing.section + _inset,
    viewBottom: _size.height,
  );
  final padding = tester
      .widget<SingleChildScrollView>(scrollView())
      .padding!
      .resolve(TextDirection.rtl);
  expect(padding.bottom, greaterThanOrEqualTo(_inset));
}

/// A screen above the bottom bar: the bar keeps the inset, and the content
/// ends 24 above the bar.
Future<void> expectAboveBottomBar(WidgetTester tester) async {
  final bar = tester.getRect(find.byType(AppBottomBar));
  expect(bar.bottom, _size.height);
  expect(bar.height, AppSizes.bottomBar + _inset);
  // What can be tapped on the bar is above the inset.
  for (final index in [0, 1]) {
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

  group('a verse without its tashkeel', () {
    Future<void> open(WidgetTester tester) async {
      await start(tester);
      await analyze(tester, 'قفا نبك من ذكرى حبيب ومنزل', qifaAjuz);
      expect(find.byType(UndiacritizedView), findsOneWidget);
    }

    testWidgets('its two actions stand above the inset', (tester) async {
      await open(tester);
      final actions = tester.getRect(find.byKey(UndiacritizedView.actions));
      expect(actions.bottom, _size.height);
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
}
