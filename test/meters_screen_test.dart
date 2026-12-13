import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/router/app_router.dart';
import 'package:mizan_alarood/core/router/app_routes.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/widgets/app_bottom_bar.dart';
import 'package:mizan_alarood/core/widgets/app_card.dart';
import 'package:mizan_alarood/core/widgets/app_top_bar.dart';
import 'package:mizan_alarood/core/widgets/search_field.dart';
import 'package:mizan_alarood/core/widgets/segmented_control.dart';
import 'package:mizan_alarood/core/widgets/texts.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/meters/meter_mapper.dart';
import 'package:mizan_alarood/features/meters/meter_mnemonics.dart';
import 'package:mizan_alarood/features/meters/meters_screen.dart';

import 'helpers.dart';

const _light = AppPalette.light;

/// The names of the meters in the card keyed [card], top to bottom.
List<String> namesIn(WidgetTester tester, Key card) {
  final container = containerOf(tester);
  final rows = <(double, String)>[];
  for (final meter in container.read(metersProvider)) {
    final row = find.descendant(
      of: find.byKey(card),
      matching: find.byKey(MetersScreen.rowKey(meter.number)),
    );
    if (row.evaluate().isNotEmpty) {
      rows.add((tester.getTopLeft(row).dy, meter.name));
    }
  }
  rows.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final row in rows) row.$2];
}

Future<void> openMeters(WidgetTester tester) async {
  await tester.tap(find.byKey(AppBottomBar.itemKey(2)));
  await tester.pumpAndSettle();
  expect(find.byType(MetersScreen), findsOneWidget);
}

Future<void> openMeter(WidgetTester tester, int number) async {
  containerOf(tester).read(routerProvider).go(AppRoutes.meter(number));
  await tester.pumpAndSettle();
  expect(find.byType(MeterDetailScreen), findsOneWidget);
}

void main() {
  group('the bottom bar', () {
    testWidgets('has the three places, المكتبة in the middle', (tester) async {
      await pumpApp(tester);
      final bar = tester.widget<AppBottomBar>(find.byType(AppBottomBar));
      expect(bar.items.map((item) => item.label), [
        Strings.analyzerTab,
        Strings.libraryTab,
        Strings.metersTab,
      ]);
      expect(bar.items.map((item) => item.icon), [
        Icons.balance_outlined,
        Icons.menu_book_outlined,
        Icons.format_list_bulleted_outlined,
      ]);
    });

    testWidgets('is its own bar: no Material navigation bar, no indicator', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 915));
      await pumpApp(tester);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(NavigationIndicator), findsNothing);
      expect(find.byType(BottomNavigationBar), findsNothing);

      final bar = find.byType(AppBottomBar);
      expect(tester.getSize(bar), const Size(412, 56));
      expect(tester.getBottomLeft(bar).dy, 915);
      final material = tester.widget<Material>(
        find.descendant(of: bar, matching: find.byType(Material)).first,
      );
      expect(material.color, _light.surface);
      expect(material.elevation, 0);
      final border = tester.widget<DecoratedBox>(
        find.descendant(of: bar, matching: find.byType(DecoratedBox)).first,
      );
      final top = ((border.decoration as BoxDecoration).border! as Border).top;
      expect(top.width, 1);
      expect(top.color, _light.border);
    });

    testWidgets('the place one is in is in the primary color, the others '
        'not', (tester) async {
      await pumpApp(tester);
      (Color?, Color?, double?, double?) look(int index) {
        final item = find.byKey(AppBottomBar.itemKey(index));
        final icon = tester.widget<Icon>(
          find.descendant(of: item, matching: find.byType(Icon)),
        );
        final label = tester.widget<Text>(
          find.descendant(of: item, matching: find.byType(Text)),
        );
        return (
          icon.color,
          label.style!.color,
          icon.size,
          label.style!.fontSize,
        );
      }

      expect(look(0), (_light.primary, _light.primary, 24, 11));
      expect(look(1), (_light.text2, _light.text2, 24, 11));
      expect(look(2), (_light.text2, _light.text2, 24, 11));

      await openMeters(tester);
      expect(look(0), (_light.text2, _light.text2, 24, 11));
      expect(look(1), (_light.text2, _light.text2, 24, 11));
      expect(look(2), (_light.primary, _light.primary, 24, 11));
    });

    testWidgets('sits above the system inset, and grows by it', (tester) async {
      setScreen(tester, const Size(412, 915));
      tester.view.padding = const FakeViewPadding(bottom: 48);
      tester.view.viewPadding = const FakeViewPadding(bottom: 48);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await pumpApp(tester);

      final bar = find.byType(AppBottomBar);
      expect(tester.getSize(bar).height, 56 + 48);
      for (final index in [0, 1]) {
        final item = tester.getRect(find.byKey(AppBottomBar.itemKey(index)));
        expect(item.bottom, 915 - 48);
        expect(item.height, 56);
      }
    });
  });

  group('البحور', () {
    testWidgets('names the place and says what is in it', (tester) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeters(tester);

      final title = tester.widget<Text>(
        find.descendant(
          of: find.byType(PageHeader),
          matching: find.text(Strings.metersTab),
        ),
      );
      expect(title.style!.fontSize, 24);
      final intro = tester.widget<Text>(find.text(Strings.metersIntro));
      expect(intro.style!.fontSize, 14);
      expect(intro.style!.color, _light.text2);
      expect(tester.getSize(find.byType(SearchField)).height, 44);
      expect(find.text(Strings.metersSearch), findsOneWidget);
    });

    testWidgets('lists the sixteen meters in two cards', (tester) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeters(tester);

      expect(find.text(Strings.mostUsedMeters), findsOneWidget);
      expect(find.text(Strings.otherMeters), findsOneWidget);
      expect(namesIn(tester, MetersScreen.mostUsedCard), [
        'الطويل',
        'الكامل',
        'البسيط',
        'الوافر',
        'الخفيف',
        'الرجز',
        'الرمل',
        'المتقارب',
      ]);
      // The other eight, in the traditional order.
      expect(namesIn(tester, MetersScreen.othersCard), [
        'المديد',
        'الهزج',
        'السريع',
        'المنسرح',
        'المضارع',
        'المقتضب',
        'المجتث',
        'المتدارك',
      ]);
      for (final meter in engine.meters) {
        expect(find.text(meter.name), findsOneWidget);
      }
      for (final card in [MetersScreen.mostUsedCard, MetersScreen.othersCard]) {
        expect(
          find.descendant(
            of: find.byKey(card),
            matching: find.byType(CardDivider),
          ),
          findsNWidgets(7),
        );
      }
    });

    testWidgets('a row: 48 high, the name in its column, the feet, the arrow', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeters(tester);

      final row = find.byKey(MetersScreen.rowKey(1));
      expect(tester.getSize(row).height, 48);
      final name = tester.widget<Text>(
        find.descendant(of: row, matching: find.text('الطويل')),
      );
      expect(name.style!.fontSize, 15);
      expect(name.style!.fontWeight, FontWeight.w600);
      final column = tester.widget<SizedBox>(
        find
            .ancestor(of: find.text('الطويل'), matching: find.byType(SizedBox))
            .first,
      );
      expect(column.width, 72);
      final feet = tester.widget<Text>(
        find.descendant(
          of: row,
          matching: find.text('فعولن مفاعيلن فعولن مفاعيلن'),
        ),
      );
      expect(feet.style!.fontSize, 13);
      expect(feet.style!.color, _light.text2);
      expect(feet.maxLines, 1);
      expect(feet.overflow, TextOverflow.ellipsis);
      final arrow = tester.widget<Icon>(
        find.descendant(of: row, matching: find.byType(Icon)),
      );
      expect(arrow.icon, Icons.chevron_right_outlined);
      expect(arrow.color, _light.text3);
      // In Arabic the name is on the right, the arrow on the left.
      expect(
        tester.getCenter(find.text('الطويل')).dx,
        greaterThan(tester.getCenter(find.byWidget(arrow)).dx),
      );
    });

    testWidgets('the search filters by the name of a meter', (tester) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeters(tester);

      await tester.enterText(find.byType(TextField), 'طويل');
      await tester.pumpAndSettle();
      expect(namesIn(tester, MetersScreen.mostUsedCard), ['الطويل']);
      expect(find.byKey(MetersScreen.othersCard), findsNothing);
      expect(find.text(Strings.otherMeters), findsNothing);

      // With its tashkeel, it finds the same.
      await tester.enterText(find.byType(TextField), 'الطَّوِيل');
      await tester.pumpAndSettle();
      expect(namesIn(tester, MetersScreen.mostUsedCard), ['الطويل']);

      await tester.enterText(find.byType(TextField), 'المت');
      await tester.pumpAndSettle();
      expect(namesIn(tester, MetersScreen.mostUsedCard), ['المتقارب']);
      expect(namesIn(tester, MetersScreen.othersCard), ['المتدارك']);
    });

    testWidgets('and by a foot', (tester) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeters(tester);

      await tester.enterText(find.byType(TextField), 'مفاعلتن');
      await tester.pumpAndSettle();
      expect(namesIn(tester, MetersScreen.mostUsedCard), ['الوافر']);
      expect(find.byKey(MetersScreen.othersCard), findsNothing);

      // مستفع لن of الخفيف is found whether or not the space is typed.
      await tester.enterText(find.byType(TextField), 'مستفعلن');
      await tester.pumpAndSettle();
      expect(namesIn(tester, MetersScreen.mostUsedCard), [
        'البسيط',
        'الخفيف',
        'الرجز',
      ]);
      expect(namesIn(tester, MetersScreen.othersCard), [
        'السريع',
        'المنسرح',
        'المقتضب',
        'المجتث',
      ]);
    });

    testWidgets('a search that finds nothing says so, and can be cleared', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeters(tester);
      expect(find.byKey(SearchField.clearButton), findsNothing);

      await tester.enterText(find.byType(TextField), 'ليس بحراً');
      await tester.pumpAndSettle();
      expect(find.text(Strings.noMeterFound), findsOneWidget);
      expect(find.byKey(MetersScreen.mostUsedCard), findsNothing);
      expect(find.byKey(MetersScreen.othersCard), findsNothing);

      await tester.tap(find.byKey(SearchField.clearButton));
      await tester.pumpAndSettle();
      expect(find.text(Strings.noMeterFound), findsNothing);
      expect(namesIn(tester, MetersScreen.mostUsedCard), hasLength(8));
      expect(namesIn(tester, MetersScreen.othersCard), hasLength(8));
    });

    testWidgets('a meter opens its page, and the way back leads here', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeters(tester);
      await tester.tap(find.byKey(MetersScreen.rowKey(1)));
      await tester.pumpAndSettle();
      expect(find.byType(MeterDetailScreen), findsOneWidget);
      // The page is one of the places of البحور: the bar stays.
      expect(find.byType(AppBottomBar), findsOneWidget);

      await goBack(tester);
      expect(find.byType(MetersScreen), findsOneWidget);
      await tester.tap(find.byKey(AppBottomBar.itemKey(0)));
      await tester.pumpAndSettle();
      expect(find.byKey(InputScreen.sadrField), findsOneWidget);
    });
  });

  group('صفحة البحر', () {
    testWidgets('the bar names the meter', (tester) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeter(tester, 1);
      final bar = find.byType(AppTopBar);
      expect(tester.getSize(bar).height, 56);
      final title = tester.widget<Text>(
        find.descendant(of: bar, matching: find.text('البحر الطويل')),
      );
      expect(title.style!.fontSize, 17);
      expect(find.byKey(AppTopBar.backButton), findsOneWidget);
    });

    testWidgets('the mnemonic: two centered lines of Amiri 20 on 36', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeter(tester, 1);

      final sadr = tester.widget<Text>(
        find.byKey(MeterDetailScreen.mnemonicSadr),
      );
      final ajuz = tester.widget<Text>(
        find.byKey(MeterDetailScreen.mnemonicAjuz),
      );
      expect(sadr.data, meterMnemonics[1]!.sadr);
      expect(ajuz.data, meterMnemonics[1]!.ajuz);
      for (final half in [sadr, ajuz]) {
        expect(half.style!.fontFamily, AppFonts.verse);
        expect(half.style!.fontSize, 20);
        expect(half.style!.fontSize! * half.style!.height!, closeTo(36, 0.01));
        expect(half.textAlign, TextAlign.center);
      }
      expect(
        tester.getTopLeft(find.byKey(MeterDetailScreen.mnemonicAjuz)).dy,
        tester.getBottomLeft(find.byKey(MeterDetailScreen.mnemonicSadr)).dy,
      );
      final caption = tester.widget<Text>(find.text(Strings.mnemonicCaption));
      expect(caption.data, 'مفتاح البحر · صفي الدين الحلي');
      expect(caption.style!.fontSize, 12);
      expect(caption.style!.color, _light.text2);
    });

    testWidgets('the feet of a half, each with its symbols', (tester) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeter(tester, 1);

      expect(find.text(Strings.feetPerHalf), findsOneWidget);
      final card = find.byKey(MeterDetailScreen.feetCard);
      expect(
        find.descendant(of: card, matching: find.byType(CardVerticalDivider)),
        findsNWidgets(3),
      );
      final names = tester.widgetList<Text>(
        find.descendant(of: card, matching: find.text('فعولن')),
      );
      expect(names, hasLength(2));
      expect(names.first.style!.fontSize, 14);
      expect(names.first.style!.fontWeight, FontWeight.w600);
      expect(
        find.descendant(of: card, matching: find.text('مفاعيلن')),
        findsNWidgets(2),
      );
      final symbols = find.descendant(of: card, matching: find.text('//0/0/0'));
      expect(symbols, findsNWidgets(2));
      expect(
        tester.widget<Text>(symbols.first).style!.fontFamily,
        AppFonts.mono,
      );
      expect(
        Directionality.of(tester.element(symbols.first)),
        TextDirection.ltr,
      );
    });

    testWidgets('each عروض heads the أضرب that go with it', (tester) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeter(tester, 1);

      expect(find.text(Strings.arudAndDarb), findsOneWidget);
      final card = find.byKey(MeterDetailScreen.arudCard);
      final heading = find.descendant(
        of: card,
        matching: find.text('العروض الأولى · مقبوضة'),
      );
      expect(heading, findsOneWidget);
      // The heading row stands on the second surface.
      final box = tester.widget<ColoredBox>(
        find.ancestor(of: heading, matching: find.byType(ColoredBox)).first,
      );
      expect(box.color, _light.surface2);
      final titles = [
        'الضرب الأول · صحيح',
        'الضرب الثاني · مقبوض',
        'الضرب الثالث · محذوف',
      ];
      var previous = tester.getTopLeft(heading).dy;
      for (final title in titles) {
        final row = find.descendant(of: card, matching: find.text(title));
        expect(row, findsOneWidget);
        expect(tester.getTopLeft(row).dy, greaterThan(previous));
        previous = tester.getTopLeft(row).dy;
        final rowBox = tester.widget<ColoredBox>(
          find.ancestor(of: row, matching: find.byType(ColoredBox)).first,
        );
        expect(rowBox.color, _light.surface);
      }
      // Each with its foot and its symbols.
      for (final (name, symbols) in [
        ('مفاعلن', '//0//0'),
        ('مفاعيلن', '//0/0/0'),
        ('فعولن', '//0/0'),
      ]) {
        expect(
          find.descendant(of: card, matching: find.text(name)),
          findsWidgets,
        );
        expect(
          find.descendant(of: card, matching: find.text(symbols)),
          findsWidgets,
        );
      }
    });

    testWidgets('what each foot of the حشو may become, by the name of the '
        'change', (tester) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeter(tester, 1);

      expect(find.text(Strings.hashwAllowed), findsOneWidget);
      final card = find.byKey(MeterDetailScreen.hashwCard);
      // Two feet, each once.
      expect(
        find.descendant(of: card, matching: find.byType(CardDivider)),
        findsOneWidget,
      );
      final pills = tester
          .widgetList<ChangePill>(
            find.descendant(of: card, matching: find.byType(ChangePill)),
          )
          .map((pill) => pill.label);
      expect(pills, ['قبض', 'قبض', 'كف']);
      // The unchanged foot is named plainly: what is sound has no color.
      final unchanged = tester.widgetList<Text>(
        find.descendant(of: card, matching: find.text(Strings.unchanged)),
      );
      expect(unchanged, hasLength(2));
      expect(unchanged.first.style!.color, _light.text2);
      for (final name in ['فعولُ', 'مفاعلن', 'مفاعيلُ']) {
        expect(find.descendant(of: card, matching: find.text(name)), findsOne);
      }
    });

    testWidgets('a meter with one form offers no choice of form', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeter(tester, 1);
      expect(find.byType(SegmentedControl<int>), findsNothing);
    });

    testWidgets('a meter with several forms shows the one chosen', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      // الرجز: تام، مجزوء، مشطور، منهوك.
      await openMeter(tester, 7);

      final control = find.byType(SegmentedControl<int>);
      expect(tester.getSize(control).height, 40);
      for (final form in ['تام', 'مجزوء', 'مشطور', 'منهوك']) {
        expect(
          find.descendant(of: control, matching: find.text(form)),
          findsOne,
        );
      }
      int columns() => find
          .descendant(
            of: find.byKey(MeterDetailScreen.feetCard),
            matching: find.text('مستفعلن'),
          )
          .evaluate()
          .length;
      expect(columns(), 3);

      await tester.tap(find.text('مجزوء'));
      await tester.pumpAndSettle();
      expect(columns(), 2);

      // A single line has no عروض apart from its ضرب.
      await tester.tap(find.text('مشطور'));
      await tester.pumpAndSettle();
      expect(columns(), 3);
      expect(find.text(Strings.singleLine), findsOneWidget);
      expect(find.textContaining('العروض الأولى'), findsNothing);
      expect(find.textContaining('الضرب الأول'), findsOneWidget);
    });

    testWidgets('has no word on the library: that is its own tab', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await openMeter(tester, 1);
      final page = find.byType(MeterDetailScreen);
      expect(
        find.descendant(of: page, matching: find.textContaining('المكتبة')),
        findsNothing,
      );
      expect(
        find.descendant(of: page, matching: find.textContaining('قصائد')),
        findsNothing,
      );
    });

    testWidgets('every meter page builds, with its mnemonic', (tester) async {
      setScreen(tester, const Size(412, 6000));
      await pumpApp(tester);
      final container = containerOf(tester);
      final router = container.read(routerProvider);
      for (final meter in container.read(metersProvider)) {
        router.go(AppRoutes.meter(meter.number));
        await tester.pumpAndSettle();
        expect(find.byType(MeterDetailScreen), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppTopBar),
            matching: find.text('البحر ${meter.name}'),
          ),
          findsOneWidget,
        );
        expect(find.text(meter.mnemonic!.sadr), findsOneWidget);
        expect(find.text(meter.mnemonic!.ajuz), findsOneWidget);
        // Every form of it too.
        for (final form in meter.forms.skip(1)) {
          await tester.tap(find.text(form.name));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull, reason: meter.name);
      }

      // A number that is no meter gets a plain message, not a crash.
      router.go(AppRoutes.meter(99));
      await tester.pumpAndSettle();
      expect(find.text(Strings.unknownMeter), findsOneWidget);
    });
  });
}
