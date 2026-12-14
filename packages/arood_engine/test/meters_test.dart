// Stage 2 at the level of symbols.
//
// Every half is written here as fully vowelled feet and turned into symbols
// by `symbolsOfFoot`, which only looks at the vowels of the spelling. None of
// the expected symbols come from the engine's meter data.
import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'verses.dart' show symbolsOfFeet;

/// The symbols of feet written with spaces between them.
String sym(String feet) => symbolsOfFeet(feet.split(' '));

/// Shorthands for the feet that fill most halves.
const z = 'مُسْتَفْعِلُنْ';
const f = 'فَاعِلَاتُنْ';
const k = 'مُتَفَاعِلُنْ';
const fa = 'فَعُولُنْ';
const ma = 'مَفَاعِيلُنْ';
const fl = 'فَاعِلُنْ';
const mu = 'مُفَاعَلَتُنْ';

/// One ضرب of the tables, with a verse of feet that ends in it.
class DarbCase {
  const DarbCase(
    this.meter,
    this.form,
    this.arud,
    this.darb,
    this.sadr,
    this.ajuz,
    this.darbKey,
  );

  final String meter;
  final String form;

  /// Which عروض of the form (0 for a single-line form) and which of its أضرب.
  final int arud;
  final int darb;

  final String sadr;

  /// Empty for a single-line form.
  final String ajuz;

  /// The changes of the ضرب, in the notation of the tables.
  final String darbKey;

  String get id => '$meter $form: عروض $arud، ضرب $darb ($darbKey)';
}

const tam = 'تام';
const majzu = 'مجزوء';
const mashtur = 'مشطور';
const manhuk = 'منهوك';

const darbCases = <DarbCase>[
  // الطويل
  DarbCase(
    'الطويل',
    tam,
    1,
    1,
    '$fa $ma $fa مَفَاعِلُنْ',
    '$fa $ma $fa $ma',
    'سالم',
  ),
  DarbCase(
    'الطويل',
    tam,
    1,
    2,
    '$fa $ma $fa مَفَاعِلُنْ',
    '$fa $ma $fa مَفَاعِلُنْ',
    'قبض',
  ),
  DarbCase(
    'الطويل',
    tam,
    1,
    3,
    '$fa $ma $fa مَفَاعِلُنْ',
    '$fa $ma $fa $fa',
    'حذف',
  ),
  // المديد
  DarbCase('المديد', majzu, 1, 1, '$f $fl $f', '$f $fl $f', 'سالم'),
  DarbCase('المديد', majzu, 2, 1, '$f $fl $fl', '$f $fl فَاعِلَانْ', 'قصر'),
  DarbCase('المديد', majzu, 2, 2, '$f $fl $fl', '$f $fl $fl', 'حذف'),
  DarbCase('المديد', majzu, 2, 3, '$f $fl $fl', '$f $fl فَعْلُنْ', 'بتر'),
  DarbCase(
    'المديد',
    majzu,
    3,
    1,
    '$f $fl فَعِلُنْ',
    '$f $fl فَعِلُنْ',
    'حذف+خبن',
  ),
  DarbCase('المديد', majzu, 3, 2, '$f $fl فَعِلُنْ', '$f $fl فَعْلُنْ', 'بتر'),
  // البسيط
  DarbCase(
    'البسيط',
    tam,
    1,
    1,
    '$z $fl $z فَعِلُنْ',
    '$z $fl $z فَعِلُنْ',
    'خبن',
  ),
  DarbCase(
    'البسيط',
    tam,
    1,
    2,
    '$z $fl $z فَعِلُنْ',
    '$z $fl $z فَعْلُنْ',
    'قطع',
  ),
  DarbCase(
    'البسيط',
    majzu,
    1,
    1,
    '$z $fl $z',
    '$z $fl مُسْتَفْعِلَانْ',
    'تذييل',
  ),
  DarbCase('البسيط', majzu, 1, 2, '$z $fl $z', '$z $fl $z', 'سالم'),
  DarbCase('البسيط', majzu, 1, 3, '$z $fl $z', '$z $fl مُسْتَفْعِلْ', 'قطع'),
  DarbCase(
    'البسيط',
    majzu,
    2,
    1,
    '$z $fl مُسْتَفْعِلْ',
    '$z $fl مُسْتَفْعِلْ',
    'قطع',
  ),
  // الوافر
  DarbCase('الوافر', tam, 1, 1, '$mu $mu $fa', '$mu $mu $fa', 'قطف'),
  DarbCase('الوافر', majzu, 1, 1, '$mu $mu', '$mu $mu', 'سالم'),
  DarbCase('الوافر', majzu, 1, 2, '$mu $mu', '$mu مُفَاعَلْتُنْ', 'عصب'),
  // الكامل
  DarbCase('الكامل', tam, 1, 1, '$k $k $k', '$k $k $k', 'سالم'),
  DarbCase('الكامل', tam, 1, 2, '$k $k $k', '$k $k مُتَفَاعِلْ', 'قطع'),
  DarbCase('الكامل', tam, 1, 3, '$k $k $k', '$k $k فَعْلُنْ', 'حذذ+إضمار'),
  DarbCase('الكامل', tam, 2, 1, '$k $k فَعِلُنْ', '$k $k فَعِلُنْ', 'حذذ'),
  DarbCase(
    'الكامل',
    tam,
    2,
    2,
    '$k $k فَعِلُنْ',
    '$k $k فَعْلُنْ',
    'حذذ+إضمار',
  ),
  DarbCase('الكامل', majzu, 1, 1, '$k $k', '$k مُتَفَاعِلَاتُنْ', 'ترفيل'),
  DarbCase('الكامل', majzu, 1, 2, '$k $k', '$k مُتَفَاعِلَانْ', 'تذييل'),
  DarbCase('الكامل', majzu, 1, 3, '$k $k', '$k $k', 'سالم'),
  DarbCase('الكامل', majzu, 1, 4, '$k $k', '$k مُتَفَاعِلْ', 'قطع'),
  // الهزج
  DarbCase('الهزج', majzu, 1, 1, '$ma $ma', '$ma $ma', 'سالم'),
  DarbCase('الهزج', majzu, 1, 2, '$ma $ma', '$ma $fa', 'حذف'),
  // الرجز
  DarbCase('الرجز', tam, 1, 1, '$z $z $z', '$z $z $z', 'سالم'),
  DarbCase('الرجز', tam, 1, 2, '$z $z $z', '$z $z مُسْتَفْعِلْ', 'قطع'),
  DarbCase('الرجز', majzu, 1, 1, '$z $z', '$z $z', 'سالم'),
  DarbCase('الرجز', mashtur, 0, 1, '$z $z $z', '', 'سالم'),
  DarbCase('الرجز', manhuk, 0, 1, '$z $z', '', 'سالم'),
  // الرمل
  DarbCase('الرمل', tam, 1, 1, '$f $f $fl', '$f $f $f', 'سالم'),
  DarbCase('الرمل', tam, 1, 2, '$f $f $fl', '$f $f فَاعِلَانْ', 'قصر'),
  DarbCase('الرمل', tam, 1, 3, '$f $f $fl', '$f $f $fl', 'حذف'),
  DarbCase('الرمل', majzu, 1, 1, '$f $f', '$f فَاعِلَاتَانْ', 'تسبيغ'),
  DarbCase('الرمل', majzu, 1, 2, '$f $f', '$f $f', 'سالم'),
  DarbCase('الرمل', majzu, 1, 3, '$f $f', '$f $fl', 'حذف'),
  // السريع
  DarbCase('السريع', tam, 1, 1, '$z $z $fl', '$z $z فَاعِلَانْ', 'طي+وقف'),
  DarbCase('السريع', tam, 1, 2, '$z $z $fl', '$z $z $fl', 'طي+كشف'),
  DarbCase('السريع', tam, 1, 3, '$z $z $fl', '$z $z فَعْلُنْ', 'صلم'),
  DarbCase('السريع', tam, 2, 1, '$z $z فَعِلُنْ', '$z $z فَعِلُنْ', 'خبل+كشف'),
  DarbCase('السريع', mashtur, 0, 1, '$z $z مَفْعُولَانْ', '', 'وقف'),
  DarbCase('السريع', mashtur, 0, 2, '$z $z مَفْعُولُنْ', '', 'كشف'),
  // المنسرح
  DarbCase(
    'المنسرح',
    tam,
    1,
    1,
    '$z مَفْعُولَاتُ $z',
    '$z مَفْعُولَاتُ مُسْتَعِلُنْ',
    'طي',
  ),
  DarbCase('المنسرح', manhuk, 0, 1, '$z مَفْعُولَانْ', '', 'وقف'),
  DarbCase('المنسرح', manhuk, 0, 2, '$z مَفْعُولُنْ', '', 'كشف'),
  // الخفيف
  DarbCase('الخفيف', tam, 1, 1, '$f $z $f', '$f $z $f', 'سالم'),
  DarbCase('الخفيف', tam, 1, 2, '$f $z $f', '$f $z $fl', 'حذف'),
  DarbCase('الخفيف', tam, 2, 1, '$f $z $fl', '$f $z $fl', 'حذف'),
  DarbCase('الخفيف', majzu, 1, 1, '$f $z', '$f $z', 'سالم'),
  DarbCase('الخفيف', majzu, 1, 2, '$f $z', '$f $fa', 'خبن+قصر'),
  // المضارع، المقتضب، المجتث
  DarbCase('المضارع', majzu, 1, 1, 'مَفَاعِيلُ $f', 'مَفَاعِيلُ $f', 'سالم'),
  DarbCase(
    'المقتضب',
    majzu,
    1,
    1,
    'مَفْعُلَاتُ مُسْتَعِلُنْ',
    'مَفْعُلَاتُ مُسْتَعِلُنْ',
    'طي',
  ),
  DarbCase('المجتث', majzu, 1, 1, '$z $f', '$z $f', 'سالم'),
  // المتقارب
  DarbCase('المتقارب', tam, 1, 1, '$fa $fa $fa $fa', '$fa $fa $fa $fa', 'سالم'),
  DarbCase(
    'المتقارب',
    tam,
    1,
    2,
    '$fa $fa $fa $fa',
    '$fa $fa $fa فَعُولْ',
    'قصر',
  ),
  DarbCase(
    'المتقارب',
    tam,
    1,
    3,
    '$fa $fa $fa $fa',
    '$fa $fa $fa فَعَلْ',
    'حذف',
  ),
  DarbCase('المتقارب', tam, 1, 4, '$fa $fa $fa $fa', '$fa $fa $fa فَعْ', 'بتر'),
  DarbCase('المتقارب', majzu, 1, 1, '$fa $fa فَعَلْ', '$fa $fa فَعَلْ', 'حذف'),
  DarbCase('المتقارب', majzu, 1, 2, '$fa $fa فَعَلْ', '$fa $fa فَعْ', 'بتر'),
  // المتدارك
  DarbCase('المتدارك', tam, 1, 1, '$fl $fl $fl $fl', '$fl $fl $fl $fl', 'سالم'),
  DarbCase('المتدارك', majzu, 1, 1, '$fl $fl $fl', '$fl $fl $f', 'ترفيل'),
  DarbCase(
    'المتدارك',
    majzu,
    1,
    2,
    '$fl $fl $fl',
    '$fl $fl فَاعِلَانْ',
    'تذييل',
  ),
  DarbCase('المتدارك', majzu, 1, 3, '$fl $fl $fl', '$fl $fl $fl', 'سالم'),
];

/// The matches of a verse of feet.
List<MeterMatch> match(String sadr, [String ajuz = '']) =>
    matchSymbols(sym(sadr), ajuz.isEmpty ? '' : sym(ajuz));

/// The matches of a verse of feet that belong to one form.
List<MeterMatch> matchIn(
  String meter,
  String form,
  String sadr, [
  String ajuz = '',
]) => [
  for (final m in match(sadr, ajuz))
    if (m.meter.name == meter && m.form.name == form) m,
];

List<List<String>> changesOf(List<ScannedFoot> feet) => [
  for (final foot in feet) foot.changeNames,
];

void main() {
  group('the foot table', () {
    // The table of the specification, typed again by hand:
    // base foot -> { changes: symbols }.
    const expected = <String, Map<String, String>>{
      'فعولن': {
        'سالم': '//0/0',
        'قبض': '//0/',
        'حذف': '//0',
        'قصر': '//00',
        'بتر': '/0',
      },
      'مفاعيلن': {
        'سالم': '//0/0/0',
        'قبض': '//0//0',
        'كف': '//0/0/',
        'حذف': '//0/0',
      },
      'فاعلن': {
        'سالم': '/0//0',
        'خبن': '///0',
        'تشعيث': '/0/0',
        // Not in the foot table, but البسيط needs it: فعْلن(قطع).
        'قطع': '/0/0',
        'تذييل': '/0//00',
        'ترفيل': '/0//0/0',
      },
      'مستفعلن': {
        'سالم': '/0/0//0',
        'خبن': '//0//0',
        'طي': '/0///0',
        'خبل': '////0',
        'قطع': '/0/0/0',
        'خبن+قطع': '//0/0',
        'تذييل': '/0/0//00',
      },
      'مستفع لن': {
        'سالم': '/0/0//0',
        'خبن': '//0//0',
        'كف': '/0/0//',
        'خبن+قصر': '//0/0',
      },
      'متفاعلن': {
        'سالم': '///0//0',
        'إضمار': '/0/0//0',
        'وقص': '//0//0',
        'خزل': '/0///0',
        'قطع': '///0/0',
        'إضمار+قطع': '/0/0/0',
        'حذذ': '///0',
        'حذذ+إضمار': '/0/0',
        'تذييل': '///0//00',
        'إضمار+تذييل': '/0/0//00',
        'ترفيل': '///0//0/0',
        'إضمار+ترفيل': '/0/0//0/0',
      },
      'مفاعلتن': {
        'سالم': '//0///0',
        'عصب': '//0/0/0',
        'عقل': '//0//0',
        'قطف': '//0/0',
      },
      'فاعلاتن': {
        'سالم': '/0//0/0',
        'خبن': '///0/0',
        'كف': '/0//0/',
        'شكل': '///0/',
        'حذف': '/0//0',
        'حذف+خبن': '///0',
        'قصر': '/0//00',
        'قصر+خبن': '///00',
        'تشعيث': '/0/0/0',
        'تسبيغ': '/0//0/00',
        'تسبيغ+خبن': '///0/00',
        'بتر': '/0/0',
      },
      'مفعولاتُ': {
        'سالم': '/0/0/0/',
        'خبن': '//0/0/',
        'طي': '/0//0/',
        'طي+كشف': '/0//0',
        'طي+وقف': '/0//00',
        'خبل+كشف': '///0',
        'صلم': '/0/0',
        'وقف': '/0/0/00',
        'كشف': '/0/0/0',
        'خبن+وقف': '//0/00',
        'خبن+كشف': '//0/0',
      },
      'فاع لاتن': {'سالم': '/0//0/0'},
    };

    test('has the ten base feet', () {
      expect(Feet.all.map((foot) => foot.name), expected.keys);
    });

    for (final foot in Feet.all) {
      test('${foot.name} has the variants of the table', () {
        expect({
          for (final variant in foot.variants) variant.key: variant.symbols,
        }, expected[foot.name]);
        // No two variants of a foot share a key.
        expect(
          foot.variants.map((v) => v.key).toSet(),
          hasLength(foot.variants.length),
        );
      });
    }

    test('every vowelled spelling used below reads as its table symbols', () {
      expect(sym('فَعُولُ'), '//0/');
      expect(sym('فَعَلْ'), '//0');
      expect(sym('فَعُولْ'), '//00');
      expect(sym('فَعْ'), '/0');
      expect(sym('مَفَاعِيلُ'), '//0/0/');
      expect(sym('فَعْلُنْ'), '/0/0');
      expect(sym('فَاعِلَانْ'), '/0//00');
      expect(sym('مُسْتَعِلُنْ'), '/0///0');
      expect(sym('مُتَعِلُنْ'), '////0');
      expect(sym('مُسْتَفْعِلْ'), '/0/0/0');
      expect(sym('مُسْتَفْعِلَانْ'), '/0/0//00');
      expect(sym('مُسْتَفْعِلُ'), '/0/0//');
      expect(sym('مُتْفَاعِلُنْ'), '/0/0//0');
      expect(sym('مُفْتَعِلُنْ'), '/0///0');
      expect(sym('مُتَفَاعِلْ'), '///0/0');
      expect(sym('مُتْفَاعِلْ'), '/0/0/0');
      expect(sym('مُتَفَاعِلَانْ'), '///0//00');
      expect(sym('مُتَفَاعِلَاتُنْ'), '///0//0/0');
      expect(sym('مُفَاعَلْتُنْ'), '//0/0/0');
      expect(sym('مُفَاعَتُنْ'), '//0//0');
      expect(sym('فَعِلَاتُنْ'), '///0/0');
      expect(sym('فَاعِلَاتُ'), '/0//0/');
      expect(sym('فَعِلَاتُ'), '///0/');
      expect(sym('فَعِلَانْ'), '///00');
      expect(sym('فَالَاتُنْ'), '/0/0/0');
      expect(sym('فَاعِلَاتَانْ'), '/0//0/00');
      expect(sym('مَفْعُولَاتُ'), '/0/0/0/');
      expect(sym('مَعُولَاتُ'), '//0/0/');
      expect(sym('مَفْعُلَاتُ'), '/0//0/');
      expect(sym('مَفْعُولَانْ'), '/0/0/00');
      expect(sym('مَفْعُولُنْ'), '/0/0/0');
    });
  });

  group('the meter tables', () {
    test('there are sixteen meters, numbered in the traditional order', () {
      expect(meters.map((m) => m.number), List.generate(16, (i) => i + 1));
      expect(meters.map((m) => m.name), [
        'الطويل',
        'المديد',
        'البسيط',
        'الوافر',
        'الكامل',
        'الهزج',
        'الرجز',
        'الرمل',
        'السريع',
        'المنسرح',
        'الخفيف',
        'المضارع',
        'المقتضب',
        'المجتث',
        'المتقارب',
        'المتدارك',
      ]);
    });

    test('the ranks give the order that settles ties', () {
      final byRank = [...meters]..sort((a, b) => a.rank.compareTo(b.rank));
      expect(byRank.map((m) => m.rank), List.generate(16, (i) => i + 1));
      expect(byRank.map((m) => m.name), [
        'الطويل',
        'الكامل',
        'البسيط',
        'الوافر',
        'الخفيف',
        'الرجز',
        'الرمل',
        'المتقارب',
        'السريع',
        'المنسرح',
        'المتدارك',
        'الهزج',
        'المديد',
        'المجتث',
        'المقتضب',
        'المضارع',
      ]);
    });

    test('every variant a table names exists in its foot', () {
      for (final meter in meters) {
        for (final form in meter.forms) {
          final slots = [
            ...form.hashw,
            ...form.finals,
            for (final group in form.aruds) ...[group.arud, ...group.durub],
          ];
          for (final slot in slots) {
            expect(slot.variants, hasLength(slot.keys.length));
          }
        }
      }
    });

    test('the table has 67 ضرب entries', () {
      expect(meters.fold<int>(0, (n, meter) => n + meter.darbCount), 67);
    });

    test('each meter has its traditional number of أضرب', () {
      expect(
        {for (final meter in meters) meter.name: meter.darbCount},
        {
          'الطويل': 3,
          'المديد': 6,
          'البسيط': 6,
          'الوافر': 3,
          'الكامل': 9,
          'الهزج': 2,
          'الرجز': 5,
          'الرمل': 6,
          'السريع': 6,
          'المنسرح': 3,
          'الخفيف': 5,
          'المضارع': 1,
          'المقتضب': 1,
          'المجتث': 1,
          'المتقارب': 6,
          'المتدارك': 4,
        },
      );
    });

    test('patterns are built for every meter', () {
      for (final meter in meters) {
        expect(patternCount(meter), greaterThan(0), reason: meter.name);
      }
      expect(
        patternCount(),
        meters.fold<int>(0, (n, meter) => n + patternCount(meter)),
      );
    });
  });

  group('one verse per ضرب', () {
    test('the list has one case for each of the 67 entries', () {
      expect(darbCases, hasLength(67));
      final entries = {
        for (final c in darbCases) '${c.meter}/${c.form}/${c.arud}/${c.darb}',
      };
      expect(entries, hasLength(67));
      // The same count per meter as the tables.
      final perMeter = <String, int>{};
      for (final c in darbCases) {
        perMeter[c.meter] = (perMeter[c.meter] ?? 0) + 1;
      }
      expect(perMeter, {
        for (final meter in meters) meter.name: meter.darbCount,
      });
    });

    for (final c in darbCases) {
      test(c.id, () {
        final found = matchIn(c.meter, c.form, c.sadr, c.ajuz);
        expect(found, isNotEmpty, reason: 'no match in ${c.meter} ${c.form}');
        final hit = found.first;
        expect(hit.arudNumber, c.arud);
        expect(hit.darbNumber, c.darb);
        expect(hit.darb.variant.key, c.darbKey);
        expect(hit.isMusarra, isFalse);
        expect(hit.isSingleLine, c.ajuz.isEmpty);

        // The feet cover the symbols exactly.
        final sadrSymbols = sym(c.sadr);
        expect(hit.sadrFeet.map((foot) => foot.symbols).join(), sadrSymbols);
        expect(hit.sadrFeet.first.start, 0);
        expect(hit.sadrFeet.last.end, sadrSymbols.length);
        if (c.ajuz.isNotEmpty) {
          final ajuzSymbols = sym(c.ajuz);
          expect(hit.ajuzFeet.map((foot) => foot.symbols).join(), ajuzSymbols);
          expect(hit.ajuzFeet.last.end, ajuzSymbols.length);
        }

        // With unchanged feet in the حشو, this form is also the best match.
        final best = match(c.sadr, c.ajuz).first;
        expect('${best.meter.name} ${best.form.name}', '${c.meter} ${c.form}');
      });
    }
  });

  group('changes in the حشو', () {
    void expectFeet(
      String meter,
      String form,
      String sadr,
      String ajuz,
      List<List<String>> sadrChanges,
      List<List<String>> ajuzChanges, {
      required int cost,
    }) {
      final found = matchIn(meter, form, sadr, ajuz);
      expect(found, isNotEmpty, reason: '$meter $form');
      expect(changesOf(found.first.sadrFeet), sadrChanges);
      expect(changesOf(found.first.ajuzFeet), ajuzChanges);
      expect(found.first.cost, cost);
    }

    test('الطويل: قبض and كف', () {
      expectFeet(
        'الطويل',
        tam,
        'فَعُولُ مَفَاعِيلُ فَعُولُ مَفَاعِلُنْ',
        '$fa مَفَاعِلُنْ فَعُولُ $ma',
        [
          ['قبض'],
          ['كف'],
          ['قبض'],
          ['قبض'],
        ],
        [
          [],
          ['قبض'],
          ['قبض'],
          [],
        ],
        cost: 6,
      );
    });

    test('البسيط: خبن، طي and the rare خبل', () {
      expectFeet(
        'البسيط',
        tam,
        'مُتَفْعِلُنْ فَعِلُنْ مُسْتَعِلُنْ فَعِلُنْ',
        'مُتَعِلُنْ $fl $z فَعِلُنْ',
        [
          ['خبن'],
          ['خبن'],
          ['طي'],
          ['خبن'],
        ],
        [
          ['خبل'],
          [],
          [],
          ['خبن'],
        ],
        cost: 8,
      );
    });

    test('الكامل: إضمار and the rare وقص and خزل', () {
      expectFeet(
        'الكامل',
        tam,
        'مُتْفَاعِلُنْ مَفَاعِلُنْ مُفْتَعِلُنْ',
        '$k مُتْفَاعِلُنْ مُتْفَاعِلْ',
        [
          ['إضمار'],
          ['وقص'],
          ['خزل'],
        ],
        [
          [],
          ['إضمار'],
          ['إضمار', 'قطع'],
        ],
        cost: 10,
      );
    });

    test('الوافر: عصب and the rare عقل', () {
      expectFeet(
        'الوافر',
        tam,
        'مُفَاعَلْتُنْ مُفَاعَتُنْ $fa',
        '$mu مُفَاعَلْتُنْ $fa',
        [
          ['عصب'],
          ['عقل'],
          ['قطف'],
        ],
        [
          [],
          ['عصب'],
          ['قطف'],
        ],
        cost: 7,
      );
    });

    test('الرجز: خبل، طي، خبن and a ضرب with خبن+قطع', () {
      expectFeet(
        'الرجز',
        tam,
        'مُتَعِلُنْ مُسْتَعِلُنْ مُتَفْعِلُنْ',
        '$z مُتَفْعِلُنْ $fa',
        [
          ['خبل'],
          ['طي'],
          ['خبن'],
        ],
        [
          [],
          ['خبن'],
          ['خبن', 'قطع'],
        ],
        cost: 8,
      );
    });

    test('الرمل: خبن، كف and the rare شكل', () {
      expectFeet(
        'الرمل',
        tam,
        'فَعِلَاتُ فَاعِلَاتُ فَعِلُنْ',
        'فَعِلَاتُنْ $f فَعِلَانْ',
        [
          ['شكل'],
          ['كف'],
          ['حذف', 'خبن'],
        ],
        [
          ['خبن'],
          [],
          ['قصر', 'خبن'],
        ],
        cost: 9,
      );
    });

    test('الخفيف: كف is rare in مستفع لن', () {
      expectFeet(
        'الخفيف',
        tam,
        'فَعِلَاتُنْ مُسْتَفْعِلُ فَالَاتُنْ',
        'فَاعِلَاتُ مُتَفْعِلُنْ فَعِلُنْ',
        [
          ['خبن'],
          ['كف'],
          ['تشعيث'],
        ],
        [
          ['كف'],
          ['خبن'],
          ['حذف', 'خبن'],
        ],
        cost: 9,
      );
    });

    test('المنسرح: خبن and طي in مفعولاتُ', () {
      expectFeet(
        'المنسرح',
        tam,
        'مُتَفْعِلُنْ مَعُولَاتُ مُسْتَعِلُنْ',
        'مُسْتَعِلُنْ مَفْعُلَاتُ مُسْتَعِلُنْ',
        [
          ['خبن'],
          ['خبن'],
          ['طي'],
        ],
        [
          ['طي'],
          ['طي'],
          ['طي'],
        ],
        cost: 6,
      );
    });

    test('المنسرح: an unchanged مفعولاتُ is the rare shape', () {
      expectFeet(
        'المنسرح',
        tam,
        '$z مَفْعُولَاتُ $z',
        '$z مَفْعُولَاتُ مُسْتَعِلُنْ',
        [[], [], []],
        [
          [],
          [],
          ['طي'],
        ],
        cost: 7,
      );
    });

    test('السريع', () {
      expectFeet(
        'السريع',
        tam,
        'مُتَفْعِلُنْ مُسْتَعِلُنْ $fl',
        'مُتَعِلُنْ $z فَاعِلَانْ',
        [
          ['خبن'],
          ['طي'],
          ['طي', 'كشف'],
        ],
        [
          ['خبل'],
          [],
          ['طي', 'وقف'],
        ],
        cost: 9,
      );
    });

    test('المديد', () {
      expectFeet(
        'المديد',
        majzu,
        'فَعِلَاتُنْ فَعِلُنْ فَعِلَاتُنْ',
        'فَاعِلَاتُ $fl $f',
        [
          ['خبن'],
          ['خبن'],
          ['خبن'],
        ],
        [
          ['كف'],
          [],
          [],
        ],
        cost: 4,
      );
    });

    test('المتقارب: قبض, also in the عروض', () {
      expectFeet(
        'المتقارب',
        tam,
        'فَعُولُ $fa فَعُولُ فَعُولُ',
        '$fa فَعُولُ $fa فَعَلْ',
        [
          ['قبض'],
          [],
          ['قبض'],
          ['قبض'],
        ],
        [
          [],
          ['قبض'],
          [],
          ['حذف'],
        ],
        cost: 5,
      );
    });

    test('الهزج: قبض and كف', () {
      expectFeet(
        'الهزج',
        majzu,
        'مَفَاعِلُنْ مَفَاعِيلُ',
        'مَفَاعِيلُ $ma',
        [
          ['قبض'],
          ['كف'],
        ],
        [
          ['كف'],
          [],
        ],
        cost: 3,
      );
    });

    test('المجتث', () {
      expectFeet(
        'المجتث',
        majzu,
        'مُسْتَفْعِلُ فَعِلَاتُنْ',
        'مُتَفْعِلُنْ فَالَاتُنْ',
        [
          ['كف'],
          ['خبن'],
        ],
        [
          ['خبن'],
          ['تشعيث'],
        ],
        cost: 6,
      );
    });

    test('المقتضب with خبن', () {
      expectFeet(
        'المقتضب',
        majzu,
        'مَعُولَاتُ مُسْتَعِلُنْ',
        'مَفْعُلَاتُ مُسْتَعِلُنْ',
        [
          ['خبن'],
          ['طي'],
        ],
        [
          ['طي'],
          ['طي'],
        ],
        cost: 4,
      );
    });

    test('المتدارك: خبن and تشعيث', () {
      expectFeet(
        'المتدارك',
        tam,
        'فَعْلُنْ فَعِلُنْ فَعْلُنْ فَعِلُنْ',
        'فَعِلُنْ فَعِلُنْ $fl فَعْلُنْ',
        [
          ['تشعيث'],
          ['خبن'],
          ['تشعيث'],
          ['خبن'],
        ],
        [
          ['خبن'],
          ['خبن'],
          [],
          ['تشعيث'],
        ],
        cost: 7,
      );
    });

    test('مخلع البسيط: خبن+قطع in both عروض and ضرب', () {
      final found = matchIn('البسيط', majzu, '$z $fl $fa', '$z $fl $fa');
      expect(found, isNotEmpty);
      expect(found.first.arudNumber, 2);
      expect(found.first.arud.changeNames, ['خبن', 'قطع']);
      expect(found.first.darb.changeNames, ['خبن', 'قطع']);
      expect(match('$z $fl $fa', '$z $fl $fa').first.meter.name, 'البسيط');
    });

    test('a required ضرب built on a rare change counts as common', () {
      // فعِلن in السريع is خبل+كشف: 1 + 1, not 3 + 1.
      final found = matchIn('السريع', tam, '$z $z فَعِلُنْ', '$z $z فَعِلُنْ');
      expect(found.first.cost, 4);
      // So it ranks before الكامل الأحذ with every foot مضمر (3 + 3).
      final all = match('$z $z فَعِلُنْ', '$z $z فَعِلُنْ');
      expect(all.map((m) => m.meter.name), ['السريع', 'الكامل']);
      expect(all.last.cost, 6);
    });
  });

  group('المراقبة', () {
    test('المضارع never has an unchanged مفاعيلن', () {
      final found = match('$ma $f', '$ma $f');
      expect(found.where((m) => m.meter.name == 'المضارع'), isEmpty);
      // With قبض or كف it fits.
      expect(
        matchIn('المضارع', majzu, 'مَفَاعِيلُ $f', 'مَفَاعِيلُ $f'),
        isNotEmpty,
      );
      expect(
        matchIn('المضارع', majzu, 'مَفَاعِلُنْ $f', 'مَفَاعِلُنْ $f'),
        isNotEmpty,
      );
    });

    test('المقتضب never has an unchanged مفعولاتُ', () {
      final found = match(
        'مَفْعُولَاتُ مُسْتَعِلُنْ',
        'مَفْعُولَاتُ مُسْتَعِلُنْ',
      );
      expect(found.where((m) => m.meter.name == 'المقتضب'), isEmpty);
      expect(
        matchIn(
          'المقتضب',
          majzu,
          'مَعُولَاتُ مُسْتَعِلُنْ',
          'مَعُولَاتُ مُسْتَعِلُنْ',
        ),
        isNotEmpty,
      );
    });
  });

  group('تصريع', () {
    test('الطويل: a first half that ends in the ضرب مفاعيلن', () {
      final best = match('$fa $ma $fa $ma', '$fa $ma $fa $ma').first;
      expect(best.meter.name, 'الطويل');
      expect(best.isMusarra, isTrue);
      expect(best.arudNumber, 1);
      expect(best.darbNumber, 1);
      expect(best.arud.changeNames, isEmpty);
    });

    test('الطويل: the regular عروض is not تصريع', () {
      final best = match(
        '$fa $ma $fa مَفَاعِلُنْ',
        '$fa $ma $fa مَفَاعِلُنْ',
      ).first;
      expect(best.meter.name, 'الطويل');
      expect(best.isMusarra, isFalse);
    });

    test('the first half must take the ضرب of its own verse', () {
      // صدر ends in مفاعيلن but the عجز ends in مفاعلن: no عروض, no تصريع.
      expect(match('$fa $ma $fa $ma', '$fa $ma $fa مَفَاعِلُنْ'), isEmpty);
    });

    test('البسيط: both halves end in فعْلن', () {
      final best = match('$z $fl $z فَعْلُنْ', '$z $fl $z فَعْلُنْ').first;
      expect(best.meter.name, 'البسيط');
      expect(best.isMusarra, isTrue);
      expect(best.darbNumber, 2);
      expect(best.darb.changeNames, ['قطع']);
    });

    test('الرمل: both halves end in فاعلاتن', () {
      final best = match('$f $f $f', '$f $f $f').first;
      expect(best.meter.name, 'الرمل');
      expect(best.form.name, tam);
      expect(best.isMusarra, isTrue);
      expect(best.darbNumber, 1);
    });

    test('المتقارب: both halves end in فعولْ', () {
      final best = match('$fa $fa $fa فَعُولْ', '$fa $fa $fa فَعُولْ').first;
      expect(best.meter.name, 'المتقارب');
      expect(best.isMusarra, isTrue);
      expect(best.darbNumber, 2);
    });

    test('a shape that is a regular عروض elsewhere in the form is regular', () {
      // الكامل: فعْلن / فعْلن is the second عروض with its second ضرب.
      final found = matchIn('الكامل', tam, '$k $k فَعْلُنْ', '$k $k فَعْلُنْ');
      expect(found, hasLength(1));
      expect(found.single.isMusarra, isFalse);
      expect(found.single.arudNumber, 2);
      expect(found.single.darbNumber, 2);
    });
  });

  group('single-line forms', () {
    test('a line alone is matched against single-line forms only', () {
      final found = match('$z $z $z');
      expect(found.map((m) => '${m.meter.name} ${m.form.name}'), [
        'الرجز $mashtur',
      ]);
      expect(found.single.isSingleLine, isTrue);
      expect(found.single.ajuzFeet, isEmpty);
      expect(found.single.arudNumber, 0);
      expect(found.single.darb.name, 'مستفعلن');

      expect(match('$z $z').map((m) => '${m.meter.name} ${m.form.name}'), [
        'الرجز $manhuk',
      ]);
    });

    test('a verse of two halves never matches a single-line form', () {
      for (final found in [
        match('$z $z $z', '$z $z $z'),
        match('$z $z', '$z $z'),
      ]) {
        expect(found, isNotEmpty);
        expect(found.where((m) => m.isSingleLine), isEmpty);
        expect(found.first.meter.name, 'الرجز');
      }
    });

    test('a line alone never matches a form of two halves', () {
      expect(match('$fa $ma $fa مَفَاعِلُنْ'), isEmpty);
      expect(match('$k $k $k'), isEmpty);
    });

    test('مشطور السريع and منهوك المنسرح', () {
      expect(match('$z $z مَفْعُولَانْ').single.meter.name, 'السريع');
      expect(
        match('مُتَفْعِلُنْ مُسْتَعِلُنْ مَفْعُولُنْ').single.meter.name,
        'السريع',
      );
      expect(match('$z مَفْعُولَانْ').single.meter.name, 'المنسرح');
      expect(match('مُسْتَعِلُنْ مَفْعُولُنْ').single.meter.name, 'المنسرح');
    });

    test('مشطور السريع takes خبن in its last foot', () {
      // فعولانْ and فعولن (al-Damamini): «لا بدَّ منه فانحدرْن وارقَيْن»,
      // «يا ربِّ إن أخطأتُ أو نسيتُ».
      for (final (last, key) in [
        ('فَعُولَانْ', 'خبن+وقف'),
        ('فَعُولُنْ', 'خبن+كشف'),
      ]) {
        final found = match('$z $z $last').single;
        expect(found.meter.name, 'السريع');
        expect(found.form.name, mashtur);
        expect(found.darb.variant.key, key);
      }
      // Not in منهوك المنسرح, nor in the السريع of two halves (that verse
      // is a الرجز مصرّع).
      expect(match('$z فَعُولُنْ'), isEmpty);
      expect(
        match('$z $z فَعُولُنْ', '$z $z فَعُولُنْ').map((m) => m.meter.name),
        ['الرجز'],
      );
    });
  });

  group('verses that fit more than one meter', () {
    test('all مستفعلن: الرجز first, then الكامل with every foot مضمر', () {
      final found = match('$z $z $z', '$z $z $z');
      expect(found.map((m) => '${m.meter.name} ${m.form.name}'), [
        'الرجز $tam',
        'الكامل $tam',
      ]);
      expect(found[0].cost, 0);
      expect(found[1].cost, 6);
      for (final foot in [...found[1].sadrFeet, ...found[1].ajuzFeet]) {
        expect(foot.changeNames, ['إضمار']);
      }
    });

    test(
      'all مفاعيلن: الهزج first, then مجزوء الوافر with every foot معصوب',
      () {
        final found = match('$ma $ma', '$ma $ma');
        expect(found.map((m) => '${m.meter.name} ${m.form.name}'), [
          'الهزج $majzu',
          'الوافر $majzu',
        ]);
        expect(found[0].cost, 0);
        expect(found[1].cost, 4);
        for (final foot in [...found[1].sadrFeet, ...found[1].ajuzFeet]) {
          expect(foot.changeNames, ['عصب']);
        }
      },
    );

    test('equal costs: the order of the meters decides', () {
      // متفعلن فاعلاتن (المجتث) is also مفاعلن فاع لاتن (المضارع): 2 and 2.
      final found = match('مَفَاعِلُنْ $f', 'مَفَاعِلُنْ $f');
      expect(found.map((m) => m.meter.name), ['المجتث', 'المضارع']);
      expect(found.map((m) => m.cost), [2, 2]);
    });

    test('candidates are sorted by cost', () {
      for (final c in darbCases) {
        final costs = match(c.sadr, c.ajuz).map((m) => m.cost).toList();
        expect(costs, [...costs]..sort(), reason: c.id);
      }
    });
  });

  test('nothing matches symbols that belong to no meter', () {
    expect(matchSymbols('/0/0/0/0/0', '/0/0/0/0/0'), isEmpty);
    expect(matchSymbols('', ''), isEmpty);
    expect(matchSymbols('//0/0'), isEmpty);
  });
}
