import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';
import 'package:mizan_alarood/features/meters/meter_mapper.dart';
import 'package:mizan_alarood/features/meters/meter_mnemonics.dart';
import 'package:mizan_alarood/features/meters/meter_models.dart';
import 'package:mizan_alarood/features/meters/meters_screen.dart';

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
      // Each with its خبن.
      expect(
        mashtur.aruds.single.durub.map(
          (d) => [for (final v in d.variants) v.name],
        ),
        [
          ['مفعولانْ', 'فعولانْ'],
          ['مفعولن', 'فعولن'],
        ],
      );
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

  group('what the new page asks of the mapper', () {
    test('the feet of a half one by one, each with its unchanged symbols', () {
      final tawil = named('الطويل').forms.single;
      expect(tawil.footCells.map((cell) => cell.name), [
        'فعولن',
        'مفاعيلن',
        'فعولن',
        'مفاعيلن',
      ]);
      expect(tawil.footCells.map((cell) => cell.symbols), [
        '//0/0',
        '//0/0/0',
        '//0/0',
        '//0/0/0',
      ]);
      for (final meter in meters) {
        for (final form in meter.forms) {
          expect(
            form.footCells.map((cell) => cell.name).join(' '),
            form.feet,
            reason: '${meter.name} ${form.name}',
          );
        }
      }
    });

    test('an عروض and a ضرب are called by what they underwent', () {
      final arud = named('الطويل').forms.single.aruds.single;
      expect(arud.state, 'مقبوضة');
      expect(arud.durub.map((d) => d.state), ['صحيح', 'مقبوض', 'محذوف']);
      // One that has a choice names each.
      final madid = named('المديد').forms.single.aruds.first;
      expect(madid.state, 'صحيحة أو مخبونة');
      expect(madid.durub.single.state, 'صحيح أو مخبون');
      // A single line has no عروض to call anything.
      expect(named('السريع').forms.last.aruds.single.state, isEmpty);
    });

    test('a meter answers a search by its name or by a foot', () {
      final tawil = named('الطويل');
      expect(tawil.matches(''), isTrue);
      expect(tawil.matches('  '), isTrue);
      expect(tawil.matches('طويل'), isTrue);
      expect(tawil.matches('الطويل'), isTrue);
      expect(tawil.matches('الطَّوِيلُ'.substring(0, 7)), isTrue);
      expect(tawil.matches('مفاعيلن'), isTrue);
      expect(tawil.matches('فعو'), isTrue);
      expect(tawil.matches('مستفعلن'), isFalse);
      expect(tawil.matches('كامل'), isFalse);
      // A foot of a lesser form counts, and a space inside a foot does not.
      expect(named('الخفيف').matches('مستفعلن'), isTrue);
      expect(named('الخفيف').matches('مستفع لن'), isTrue);
      expect(meters.where((m) => m.matches('مفاعلتن')).map((m) => m.name), [
        'الوافر',
      ]);
    });

    test('the most used meters are eight of the sixteen', () {
      expect(mostUsedMeterNumbers.map((n) => named_(meters, n)), [
        'الطويل',
        'الكامل',
        'البسيط',
        'الوافر',
        'الخفيف',
        'الرجز',
        'الرمل',
        'المتقارب',
      ]);
    });
  });
}

/// The name of the meter numbered [number].
String named_(List<MeterView> meters, int number) =>
    meters.firstWhere((meter) => meter.number == number).name;
