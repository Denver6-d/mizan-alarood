import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/widgets/app_card.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/history/history.dart';
import 'package:mizan_alarood/features/history/history_section.dart';

import 'helpers.dart';

HistoryEntry entry(int n, {String headline = 'الطويل', bool fits = true}) =>
    HistoryEntry(
      sadr: 'صدر $n',
      ajuz: 'عجز $n',
      headline: headline,
      fits: fits,
    );

String stored(List<HistoryEntry> entries) =>
    jsonEncode([for (final e in entries) e.toJson()]);

void main() {
  group('the list', () {
    test('the newest verse comes first', () {
      var list = <HistoryEntry>[];
      for (var n = 1; n <= 3; n++) {
        list = HistoryList.add(list, entry(n));
      }
      expect(list, [entry(3), entry(2), entry(1)]);
    });

    test('it holds twenty verses and drops the oldest', () {
      var list = <HistoryEntry>[];
      for (var n = 1; n <= 25; n++) {
        list = HistoryList.add(list, entry(n));
      }
      expect(HistoryList.capacity, 20);
      expect(list, hasLength(20));
      expect(list.first, entry(25));
      expect(list.last, entry(6));
      expect(list, isNot(contains(entry(5))));
    });

    test('a verse analyzed again moves to the front, once', () {
      var list = <HistoryEntry>[];
      for (var n = 1; n <= 3; n++) {
        list = HistoryList.add(list, entry(n));
      }
      list = HistoryList.add(list, entry(1, headline: 'مكسور', fits: false));
      expect(list.map((e) => e.sadr), ['صدر 1', 'صدر 3', 'صدر 2']);
      expect(list.first.headline, 'مكسور');
      expect(list.first.fits, isFalse);
    });

    test('deleting takes one verse out and keeps the order', () {
      final list = [entry(3), entry(2), entry(1)];
      expect(HistoryList.remove(list, entry(2)), [entry(3), entry(1)]);
      expect(HistoryList.remove(list, entry(9)), list);
      expect(HistoryList.remove(const [], entry(1)), isEmpty);
    });

    test('adding does not change the list it was given', () {
      final list = [entry(1)];
      HistoryList.add(list, entry(2));
      HistoryList.remove(list, entry(1));
      expect(list, [entry(1)]);
    });
  });

  group('the store', () {
    test('what is saved is read back, in order', () async {
      final preferences = await memoryPreferences();
      final store = HistoryStore(preferences);
      expect(store.load(), isEmpty);

      await store.save([entry(2), entry(1, headline: 'مكسور', fits: false)]);
      expect(HistoryStore(preferences).load(), [
        entry(2),
        entry(1, headline: 'مكسور', fits: false),
      ]);

      await store.clear();
      expect(store.load(), isEmpty);
    });

    test('unreadable data is left out, not fatal', () async {
      expect(
        HistoryStore(
          await memoryPreferences({PreferenceKeys.history: 'not json'}),
        ).load(),
        isEmpty,
      );
      expect(
        HistoryStore(
          await memoryPreferences({PreferenceKeys.history: '{"a": 1}'}),
        ).load(),
        isEmpty,
      );
      final mixed = jsonEncode([
        entry(1).toJson(),
        'nonsense',
        {'sadr': 'no other field'},
        entry(2).toJson(),
      ]);
      expect(
        HistoryStore(await memoryPreferences({PreferenceKeys.history: mixed}))
            .load(),
        [entry(1), entry(2)],
      );
    });
  });

  group('the controller', () {
    Future<ProviderContainer> container([
      Map<String, Object> saved = const {},
    ]) async {
      final preferences = await memoryPreferences(saved);
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('starts from what was saved', () async {
      final c = await container({
        PreferenceKeys.history: stored([entry(2), entry(1)]),
      });
      expect(c.read(historyProvider), [entry(2), entry(1)]);
    });

    test('records, deletes and clears, saving each time', () async {
      final c = await container();
      final preferences = c.read(sharedPreferencesProvider);
      final history = c.read(historyProvider.notifier);
      expect(c.read(historyProvider), isEmpty);

      for (var n = 1; n <= 22; n++) {
        history.record(entry(n));
      }
      expect(c.read(historyProvider), hasLength(20));
      expect(c.read(historyProvider).first, entry(22));
      expect(HistoryStore(preferences).load(), c.read(historyProvider));

      history.remove(entry(22));
      expect(c.read(historyProvider).first, entry(21));
      expect(c.read(historyProvider), hasLength(19));
      expect(HistoryStore(preferences).load(), c.read(historyProvider));

      history.clear();
      expect(c.read(historyProvider), isEmpty);
      expect(HistoryStore(preferences).load(), isEmpty);
    });
  });

  group('«آخر ما وزنت»', () {
    testWidgets('says what will be here until a verse is analyzed', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(find.text(Strings.history), findsOneWidget);
      final empty = find.byKey(HistorySection.emptyState);
      expect(empty, findsOneWidget);
      expect(empty, findsWidgets);
      expect(tester.widget(empty), isA<DashedCard>());
      final text = tester.widget<Text>(find.text(Strings.historyEmpty));
      expect(text.textAlign, TextAlign.center);
      expect(text.style!.fontSize, 14);
      expect(text.style!.color, AppPalette.light.text2);
    });

    testWidgets('a row is at least 48 high: the verse, then what was found', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 2000));
      await pumpApp(
        tester,
        stored: {
          PreferenceKeys.history: stored([
            const HistoryEntry(
              sadr: qifaSadr,
              ajuz: qifaAjuz,
              headline: 'الطويل',
              fits: true,
            ),
            entry(1, headline: 'البسيط'),
            const HistoryEntry(
              sadr: brokenSadr,
              ajuz: qifaAjuz,
              headline: 'مكسور',
              fits: false,
            ),
          ]),
        },
      );
      expect(find.byKey(HistorySection.emptyState), findsNothing);
      final rows = find.descendant(
        of: find.byType(RowsCard),
        matching: find.byType(Dismissible),
      );
      expect(rows, findsNWidgets(3));
      for (final row in rows.evaluate()) {
        expect(row.size!.height, greaterThanOrEqualTo(48));
      }
      expect(
        find.descendant(
          of: find.byType(RowsCard),
          matching: find.byType(CardDivider),
        ),
        findsNWidgets(2),
      );

      final verse = tester.widget<Text>(find.text(qifaSadr));
      expect(verse.style!.fontFamily, AppFonts.verse);
      expect(verse.style!.fontSize, 19);
      final meter = tester.widget<Text>(find.text('الطويل'));
      expect(meter.style!.fontSize, 12);
      expect(meter.style!.color, AppPalette.light.text2);
      // In Arabic the end of the row is its left side.
      expect(
        tester.getCenter(find.text('الطويل')).dx,
        lessThan(tester.getCenter(find.text(qifaSadr)).dx),
      );
      // Only what is broken takes a color.
      expect(
        tester.widget<Text>(find.text('مكسور')).style!.color,
        AppPalette.light.danger,
      );
    });

    testWidgets('an analyzed verse appears with its meter', (tester) async {
      setScreen(tester, const Size(412, 2000));
      await pumpApp(tester);
      await analyze(tester, qifaSadr, qifaAjuz);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text(Strings.history), findsOneWidget);
      final row = find.byKey(
        HistorySection.rowKey(
          const HistoryEntry(
            sadr: qifaSadr,
            ajuz: qifaAjuz,
            headline: 'الطويل',
            fits: true,
          ),
        ),
      );
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text(qifaSadr)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('الطويل')),
        findsOneWidget,
      );
      expect(containerOf(tester).read(historyProvider).single.fits, isTrue);
    });

    testWidgets('a broken verse is kept as broken, newest first', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 2000));
      await pumpApp(tester);
      await analyze(tester, qifaSadr, qifaAjuz);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await analyze(tester, brokenSadr, qifaAjuz);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      final history = containerOf(tester).read(historyProvider);
      expect(history.map((e) => e.headline), ['مكسور', 'الطويل']);
      expect(history.map((e) => e.fits), [false, true]);
      expect(find.text('مكسور'), findsOneWidget);
    });

    testWidgets('tapping a row opens its result', (tester) async {
      setScreen(tester, const Size(412, 2000));
      await pumpApp(
        tester,
        stored: {
          PreferenceKeys.history: stored([
            const HistoryEntry(
              sadr: qifaSadr,
              ajuz: qifaAjuz,
              headline: 'الطويل',
              fits: true,
            ),
          ]),
        },
      );
      expect(find.byType(InputScreen), findsOneWidget);
      // The fields stay empty: the row carries its own verse.
      await tester.tap(find.text(qifaSadr));
      await tester.pumpAndSettle();

      expect(find.byType(ResultScreen), findsOneWidget);
      expect(find.text('العروض: مفاعلن (قبض)'), findsOneWidget);
      expect(containerOf(tester).read(historyProvider), hasLength(1));
    });

    testWidgets('swiping a row deletes it', (tester) async {
      setScreen(tester, const Size(412, 2000));
      await pumpApp(
        tester,
        stored: {
          PreferenceKeys.history: stored([entry(2), entry(1)]),
        },
      );
      expect(find.text('صدر 2'), findsOneWidget);

      await tester.drag(find.text('صدر 2'), const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text('صدر 2'), findsNothing);
      expect(find.text('صدر 1'), findsOneWidget);
      expect(containerOf(tester).read(historyProvider), [entry(1)]);
      final preferences = containerOf(tester).read(sharedPreferencesProvider);
      expect(HistoryStore(preferences).load(), [entry(1)]);
    });

    testWidgets('a long press asks, then deletes', (tester) async {
      setScreen(tester, const Size(412, 2000));
      await pumpApp(
        tester,
        stored: {
          PreferenceKeys.history: stored([entry(2), entry(1)]),
        },
      );

      await tester.longPress(find.text('صدر 1'));
      await tester.pumpAndSettle();
      expect(find.text(Strings.deleteEntryQuestion), findsOneWidget);
      await tester.tap(find.text(Strings.cancel));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(historyProvider), hasLength(2));

      await tester.longPress(find.text('صدر 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.delete));
      await tester.pumpAndSettle();
      expect(find.text('صدر 1'), findsNothing);
      expect(containerOf(tester).read(historyProvider), [entry(2)]);
    });

    testWidgets('twenty rows at most are shown', (tester) async {
      setScreen(tester, const Size(412, 4000));
      await pumpApp(
        tester,
        stored: {
          PreferenceKeys.history: stored([
            for (var n = 30; n >= 1; n--) entry(n),
          ]),
        },
      );
      expect(containerOf(tester).read(historyProvider), hasLength(20));
      expect(find.text('صدر 30'), findsOneWidget);
      expect(find.text('صدر 11'), findsOneWidget);
      expect(find.text('صدر 10'), findsNothing);
    });
  });
}
