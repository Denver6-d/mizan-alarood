import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/router/app_router.dart';
import 'package:mizan_alarood/core/router/app_routes.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/widgets/app_bottom_bar.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';
import 'package:mizan_alarood/features/meters/meter_mapper.dart';
import 'package:mizan_alarood/features/meters/meter_mnemonics.dart';
import 'package:mizan_alarood/features/meters/meter_models.dart';
import 'package:mizan_alarood/features/meters/meters_screen.dart';

import 'helpers.dart';

void main() {
  final container = ProviderContainer();
  final meters = container.read(metersProvider);
  tearDownAll(container.dispose);
  MeterView named(String name) => meters.firstWhere((m) => m.name == name);

  group('the meters, as mapped from the engine', () {
    test('sixteen, in the traditional order', () {
      expect(meters.map((m) => m.number), List.generate(16, (i) => i + 1));
      expect(meters.map((m) => m.name), engine.meters.map((m) => m.name));
      expect(meters.first.name, 'الطويل');
      expect(meters.last.name, 'المتدارك');
    });

    test('each shows the feet of a half of its fullest form', () {
      expect(named('الطويل').feet, 'فعولن مفاعيلن فعولن مفاعيلن');
      expect(named('البسيط').feet, 'مستفعلن فاعلن مستفعلن فاعلن');
      expect(named('الكامل').feet, 'متفاعلن متفاعلن متفاعلن');
      expect(named('الوافر').feet, 'مفاعلتن مفاعلتن مفاعلتن');
      expect(named('السريع').feet, 'مستفعلن مستفعلن مفعولاتُ');
      expect(named('المنسرح').feet, 'مستفعلن مفعولاتُ مستفعلن');
      expect(named('الخفيف').feet, 'فاعلاتن مستفع لن فاعلاتن');
      expect(named('المتقارب').feet, 'فعولن فعولن فعولن فعولن');
    });

    test('the forms of a meter', () {
      expect(named('الطويل').forms.map((f) => f.name), ['تام']);
      expect(named('الرجز').forms.map((f) => f.name), [
        'تام',
        'مجزوء',
        'مشطور',
        'منهوك',
      ]);
      expect(named('الرجز').forms.map((f) => f.isSingleLine), [
        false,
        false,
        true,
        true,
      ]);
      expect(named('الكامل').forms[1].feet, 'متفاعلن متفاعلن');
    });

    test('an عروض with its أضرب', () {
      final arud = named('الطويل').forms.single.aruds.single;
      expect(arud.title, 'العروض الأولى');
      expect(arud.variants.single.name, 'مفاعلن');
      expect(arud.variants.single.changes, 'قبض');
      expect(arud.variants.single.symbols, '//0//0');
      expect(arud.durub.map((d) => d.title), [
        'الضرب الأول',
        'الضرب الثاني',
        'الضرب الثالث',
      ]);
      expect(arud.durub.map((d) => d.variants.single.name), [
        'مفاعيلن',
        'مفاعلن',
        'فعولن',
      ]);
      expect(arud.durub.map((d) => d.variants.single.changes), [
        'سالم',
        'قبض',
        'حذف',
      ]);
      expect(named('الكامل').forms.first.aruds.map((a) => a.title), [
        'العروض الأولى',
        'العروض الثانية',
      ]);
    });

    test('what each foot of the حشو may become, each foot once', () {
      final tawil = named('الطويل').forms.single.hashw;
      expect(tawil.map((o) => o.foot), ['فعولن', 'مفاعيلن']);
      expect(tawil[0].variants.map((v) => v.changes), ['سالم', 'قبض']);
      expect(tawil[1].variants.map((v) => v.changes), ['سالم', 'قبض', 'كف']);
      expect(tawil[1].variants.map((v) => v.name), [
        'مفاعيلن',
        'مفاعلن',
        'مفاعيلُ',
      ]);
      // المضارع never has the unchanged مفاعيلن.
      expect(
        named('المضارع').forms.single.hashw.single.variants
            .map((v) => v.changes),
        ['قبض', 'كف'],
      );
    });

    test('the pages show the 67 أضرب of the engine, no more and no fewer', () {
      var count = 0;
      for (final meter in meters) {
        for (final form in meter.forms) {
          for (final arud in form.aruds) {
            count += arud.durub.length;
          }
        }
      }
      expect(count, 67);
      expect(count, engine.meters.fold<int>(0, (n, m) => n + m.darbCount));
    });

    test('a single-line form has its last feet, and no عروض of its own', () {
      final mashtur = named('السريع').forms.last;
      expect(mashtur.name, 'مشطور');
      expect(mashtur.aruds.single.title, isEmpty);
      expect(mashtur.aruds.single.variants, isEmpty);
      expect(mashtur.aruds.single.durub.map((d) => d.variants.single.name), [
        'مفعولانْ',
        'مفعولن',
      ]);
    });
  });

  group('the mnemonics', () {
    test('there is one for each meter', () {
      expect(meterMnemonics.keys, List.generate(16, (i) => i + 1));
      for (final meter in meters) {
        expect(meter.mnemonic, isNotNull, reason: meter.name);
        expect(meter.mnemonic!.sadr, isNotEmpty);
        expect(meter.mnemonic!.ajuz, isNotEmpty);
      }
    });

    test('the first is the verse of the poem, as given', () {
      expect(
        meterMnemonics[1]!.sadr,
        'طَوِيلٌ لَهُ دُونَ الْبُحُورِ فَضَائِلُ',
      );
      expect(meterMnemonics[16]!.sadr, 'حَرَكَاتُ الْمُحْدَثِ تَنْتَقِلُ');
      expect(meterMnemonics[16]!.ajuz, 'فَعِلُنْ فَعِلُنْ فَعِلُنْ فَعِلُ');
    });

    test('each is a verse in the meter it names', () {
      for (final meter in meters) {
        final view = analyzeToView(meter.mnemonic!.sadr, meter.mnemonic!.ajuz);
        expect(view.fit?.meter, meter.name, reason: meter.name);
      }
    });

    test('each has as many feet as a half of its meter', () {
      for (final meter in meters) {
        expect(
          meter.mnemonic!.ajuz.split(' ').length,
          // Two feet are written with a space inside: count each once.
          meter.feet
              .replaceAll('مستفع لن', 'مستفعلن')
              .replaceAll('فاع لاتن', 'فاعلاتن')
              .split(' ')
              .length,
          reason: meter.name,
        );
      }
    });
  });

  group('the screens', () {
    testWidgets('the bottom bar has the two places, and no third', (
      tester,
    ) async {
      await pumpApp(tester);
      final bar = tester.widget<AppBottomBar>(find.byType(AppBottomBar));
      expect(bar.items, hasLength(2));
      expect(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text(Strings.analyzerTab),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text(Strings.metersTab),
        ),
        findsOneWidget,
      );
    });

    testWidgets('البحور lists the sixteen meters', (tester) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text(Strings.metersTab),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MetersScreen), findsOneWidget);
      for (final meter in engine.meters) {
        expect(find.text(meter.name), findsOneWidget);
      }
      expect(find.text('فعولن مفاعيلن فعولن مفاعيلن'), findsOneWidget);
    });

    testWidgets('a meter opens its page', (tester) async {
      setScreen(tester, const Size(412, 3000));
      await pumpApp(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text(Strings.metersTab),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('meter-1')));
      await tester.pumpAndSettle();

      expect(find.byType(MeterDetailScreen), findsOneWidget);
      expect(find.text(Strings.mnemonic), findsOneWidget);
      // The mnemonic is set as a verse, in the verse font: its first half
      // at the start of the line, its second half below it, at the end.
      final sadr = find.byKey(MeterDetailScreen.mnemonicSadr);
      final ajuz = find.byKey(MeterDetailScreen.mnemonicAjuz);
      expect(tester.widget<Text>(sadr).data, meterMnemonics[1]!.sadr);
      expect(tester.widget<Text>(ajuz).data, meterMnemonics[1]!.ajuz);
      expect(tester.widget<Text>(sadr).style!.fontFamily, AppFonts.verse);
      expect(tester.widget<Text>(ajuz).style!.fontFamily, AppFonts.verse);
      expect(AppFonts.verse, 'Amiri');
      expect(
        tester.getTopLeft(ajuz).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(sadr).dy),
      );
      Align alignOf(Finder half) => tester.widget<Align>(
        find.ancestor(of: half, matching: find.byType(Align)).first,
      );
      expect(alignOf(sadr).alignment, AlignmentDirectional.centerStart);
      expect(alignOf(ajuz).alignment, AlignmentDirectional.centerEnd);
      expect(find.text('تام'), findsOneWidget);
      expect(find.text(Strings.hashw), findsOneWidget);
      expect(find.text('العروض الأولى'), findsOneWidget);
      expect(find.text('الضرب الثالث'), findsOneWidget);
      expect(find.text('قبض'), findsWidgets);
      expect(find.text('كف'), findsOneWidget);

      // Back to the list, and back to the first place with its state.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(MetersScreen), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text(Strings.analyzerTab),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(InputScreen.sadrField), findsOneWidget);
    });

    testWidgets('every meter page builds', (tester) async {
      setScreen(tester, const Size(412, 6000));
      await pumpApp(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(InputScreen)),
      );
      final router = container.read(routerProvider);
      for (final meter in container.read(metersProvider)) {
        router.go(AppRoutes.meter(meter.number));
        await tester.pumpAndSettle();
        expect(find.byType(MeterDetailScreen), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(meter.name),
          ),
          findsOneWidget,
        );
        expect(find.text(meter.mnemonic!.sadr), findsOneWidget);
        expect(find.text(meter.mnemonic!.ajuz), findsOneWidget);
        expect(tester.takeException(), isNull, reason: meter.name);
      }

      // A number that is no meter gets a plain message, not a crash.
      router.go(AppRoutes.meter(99));
      await tester.pumpAndSettle();
      expect(find.text(Strings.unknownMeter), findsOneWidget);
    });
  });
}
