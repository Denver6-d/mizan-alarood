import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

const qifaSadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ';
const qifaAjuz = 'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ';

/// A row that puts [top] on [cls] and spreads the rest evenly.
List<double> peaked(TashkeelClass cls, [double top = 0.9999]) => [
  for (final c in TashkeelClass.values)
    c == cls ? top : (1 - top) / (TashkeelClass.values.length - 1),
];

/// The same probability on every class.
List<double> get uniform => [
  for (final _ in TashkeelClass.values) 1 / TashkeelClass.values.length,
];

/// Rows under which the marks of [text] are the most probable ones.
List<List<double>> rowsOf(String text, [double top = 0.9999]) => [
  for (final cls in TashkeelClass.split(text).classes) peaked(cls, top),
];

/// The halves without marks, and the rows of both with the space between.
({String sadr, String ajuz, List<List<double>> probs}) verseOf(
  String sadr,
  String ajuz, [
  double top = 0.9999,
]) => (
  sadr: TashkeelClass.split(sadr).base,
  ajuz: TashkeelClass.split(ajuz).base,
  probs: [
    ...rowsOf(sadr, top),
    peaked(TashkeelClass.none, top),
    ...rowsOf(ajuz, top),
  ],
);

List<TashkeelClass> classesOf(String text) => TashkeelClass.split(text).classes;

/// The log-probability of a reading as the search counts it: over the
/// letters (here, everything but the spaces), the log of the probability of
/// the group of the chosen class.
double groupLogP(
  String base,
  List<List<double>> rows,
  List<TashkeelClass> cls,
) {
  var sum = 0.0;
  for (var i = 0; i < base.length; i++) {
    if (base[i] == ' ') continue;
    final group = cls[i].group;
    var mass = 0.0;
    for (final c in TashkeelClass.values) {
      if (c.group == group) mass += rows[i][c.index];
    }
    sum += math.log(mass);
  }
  return sum;
}

void main() {
  group('TashkeelClass', () {
    test('fifteen classes in the documented order', () {
      expect(TashkeelClass.values.map((c) => c.name), [
        'none',
        'fatha',
        'damma',
        'kasra',
        'sukun',
        'fathatan',
        'dammatan',
        'kasratan',
        'shadda',
        'shaddaFatha',
        'shaddaDamma',
        'shaddaKasra',
        'shaddaFathatan',
        'shaddaDammatan',
        'shaddaKasratan',
      ]);
      expect(TashkeelClass.none.marks, isEmpty);
      for (final c in TashkeelClass.values.skip(9)) {
        expect(c.marks, startsWith(TashkeelClass.shadda.marks));
        expect(c.marks, hasLength(2));
      }
    });

    test('each belongs to the prosodic group the meter tells apart', () {
      final groups = {
        for (final g in TashkeelGroup.values)
          g: [
            for (final c in TashkeelClass.values)
              if (c.group == g) c.name,
          ],
      };
      expect(groups, {
        TashkeelGroup.sakin: ['none', 'sukun'],
        TashkeelGroup.moving: ['fatha', 'damma', 'kasra'],
        TashkeelGroup.tanween: ['fathatan', 'dammatan', 'kasratan'],
        TashkeelGroup.shadda: ['shadda'],
        TashkeelGroup.shaddaMoving: [
          'shaddaFatha',
          'shaddaDamma',
          'shaddaKasra',
        ],
        TashkeelGroup.shaddaTanween: [
          'shaddaFathatan',
          'shaddaDammatan',
          'shaddaKasratan',
        ],
      });
    });

    test('marks are read in any order', () {
      final fatha = TashkeelClass.fatha.marks;
      final shadda = TashkeelClass.shadda.marks;
      final sukun = TashkeelClass.sukun.marks;
      expect(TashkeelClass.ofMarks(''), TashkeelClass.none);
      expect(TashkeelClass.ofMarks(fatha), TashkeelClass.fatha);
      expect(TashkeelClass.ofMarks('$fatha$shadda'), TashkeelClass.shaddaFatha);
      expect(TashkeelClass.ofMarks('$shadda$fatha'), TashkeelClass.shaddaFatha);
      expect(TashkeelClass.ofMarks('$shadda$sukun'), TashkeelClass.shadda);
      for (final c in TashkeelClass.values) {
        expect(TashkeelClass.ofMarks(c.marks), c);
      }
    });

    test('split takes the marks away, one class per character left', () {
      final (:base, :classes) = TashkeelClass.split(qifaAjuz);
      expect(base, 'بسقط اللوى بين الدخول فحومل');
      expect(classes, hasLength(base.length));
      // بِسِقْطِ: kasra, kasra, sukun, kasra; then the space.
      expect(classes.take(5), [
        TashkeelClass.kasra,
        TashkeelClass.kasra,
        TashkeelClass.sukun,
        TashkeelClass.kasra,
        TashkeelClass.none,
      ]);
      // اللِّوَى: the doubled lam, written either way.
      expect(classes[base.indexOf('لو')], TashkeelClass.shaddaKasra);
      // A dagger alif and a tatweel are not characters of the base.
      expect(TashkeelClass.split('هٰـذَا').base, 'هذا');
    });
  });

  group('GuidedDiacritizer', () {
    test('when the most probable reading scans: depth 0, certain', () {
      final v = verseOf(qifaSadr, qifaAjuz);
      final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
      expect(r.confidence, GuidedConfidence.certain);
      final best = r.best!;
      expect(best.meter.name, 'الطويل');
      expect(best.form.name, 'تام');
      expect(best.depth, 0);
      expect(classesOf(best.sadr), classesOf(qifaSadr));
      expect(classesOf(best.ajuz), classesOf(qifaAjuz));
      expect(r.margin, greaterThanOrEqualTo(6));
      expect(r.shortlist, [best]);
      // The reading scans as the engine reads it.
      expect(analyzeVerse(best.sadr, best.ajuz).best!.meter.name, 'الطويل');
      expect(best.score, best.logProbability - 0.25 * best.cost);
      final line = '${v.sadr} ${v.ajuz}';
      expect(
        best.logProbability,
        closeTo(
          groupLogP(line, v.probs, classesOf('$qifaSadr $qifaAjuz')),
          1e-9,
        ),
      );
    });

    test('a reading one group away from the most probable one is found', () {
      final v = verseOf(qifaSadr, qifaAjuz);
      // The last lam of وَمَنْزِلِ is more likely sakin than moving.
      final lam = v.sadr.length - 1;
      final probs = [...v.probs];
      probs[lam] = [
        for (final c in TashkeelClass.values)
          switch (c) {
            TashkeelClass.none => 0.59,
            TashkeelClass.kasra => 0.4,
            _ => 0.01 / 13,
          },
      ];
      // The most probable reading does not scan.
      final top = TashkeelClass.split(qifaSadr).classes.toList()
        ..[lam] = TashkeelClass.none;
      final topText = [
        for (var i = 0; i < v.sadr.length; i++) v.sadr[i] + top[i].marks,
      ].join();
      expect(analyzeVerse(topText, qifaAjuz).fits, isFalse);

      final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, probs);
      final best = r.best!;
      expect(best.meter.name, 'الطويل');
      expect(best.depth, 1);
      expect(classesOf(best.sadr), classesOf(qifaSadr));
      // Its log-probability is that of its groups, the swap included.
      final line = '${v.sadr} ${v.ajuz}';
      expect(
        best.logProbability,
        closeTo(groupLogP(line, probs, classesOf('$qifaSadr $qifaAjuz')), 1e-9),
      );
    });

    test('nothing that can scan: none', () {
      final probs = [for (var i = 0; i < 'من لا'.length; i++) uniform];
      final r = GuidedDiacritizer.analyze(
        'من',
        'لا',
        probs,
        settings: GuidedSettings.reference,
      );
      expect(r.confidence, GuidedConfidence.none);
      expect(r.meters, isEmpty);
      expect(r.best, isNull);
      expect(r.margin, isNull);
      expect(r.shortlist, isEmpty);
      expect(r.secondPass, isFalse);
      // Two letters a half, three groups each: every reading was tried.
      expect(r.readingsTried, 9 + 9);

      // The second pass tries every group of every letter, and finds
      // nothing either.
      final wider = GuidedDiacritizer.analyze('من', 'لا', probs);
      expect(wider.confidence, GuidedConfidence.none);
      expect(wider.meters, isEmpty);
      expect(wider.secondPass, isTrue);
      expect(wider.readingsTried, greaterThan(9 + 9));
    });

    group('the second pass', () {
      final kafkif = jsonDecode(
        File('test/fixtures/guided_kafkif.json').readAsStringSync(),
      ) as Map;
      final sadr = kafkif['sadr'] as String;
      final ajuz = kafkif['ajuz'] as String;
      final probs = [
        for (final row in kafkif['probs'] as List)
          [for (final p in row as List) (p as num).toDouble()],
      ];

      test('finds the meter of a verse whose reading the first pass cannot '
          'reach, as likely, never certain', () {
        expect(sadr, 'كفكف دموعك وانسحب يا عنترة');
        expect(ajuz, 'فدموع عبلة اصبحت مستعمرة');
        // The diacritizer is sure of a fatha where كَفْكِفْ has a sukun:
        // its three most probable groups do not hold the true one.
        final first = GuidedDiacritizer.analyze(
          sadr,
          ajuz,
          probs,
          settings: GuidedSettings.reference,
        );
        expect(first.confidence, GuidedConfidence.none);

        final r = GuidedDiacritizer.analyze(sadr, ajuz, probs);
        expect(r.secondPass, isTrue);
        expect(r.best!.meter.name, kafkif['meter']);
        expect(r.best!.meter.name, 'الكامل');
        // One meter only, and still no more than likely.
        expect(r.meters, hasLength(1));
        expect(r.margin, double.infinity);
        expect(r.confidence, GuidedConfidence.likely);
        expect(r.shortlist, [r.best]);
        expect(r.readingsTried, greaterThan(first.readingsTried));
        // What it suggests scans as the engine reads it.
        expect(
          analyzeVerse(r.best!.sadr, r.best!.ajuz).best!.meter.name,
          'الكامل',
        );
      });

      test('is not made for a verse the first pass decides', () {
        final v = verseOf(qifaSadr, qifaAjuz);
        final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
        expect(r.secondPass, isFalse);
        expect(r.confidence, GuidedConfidence.certain);
        expect(
          r,
          GuidedDiacritizer.analyze(
            v.sadr,
            v.ajuz,
            v.probs,
            settings: const GuidedSettings(rescuePower: null),
          ),
        );
      });

      test('keeps the marks the user typed', () {
        // The user typed كَفْكِفْ: those four rows are certain.
        final typed = [...probs];
        for (final (i, cls) in [
          TashkeelClass.fatha,
          TashkeelClass.sukun,
          TashkeelClass.kasra,
          TashkeelClass.sukun,
        ].indexed) {
          typed[i] = [
            for (final c in TashkeelClass.values) c == cls ? 1.0 : 0.0,
          ];
        }
        final r = GuidedDiacritizer.analyze(sadr, ajuz, typed);
        expect(r.best!.meter.name, 'الكامل');
        expect(r.best!.sadr, startsWith('كَفْكِفْ '));
        // With that word given, the first pass is enough.
        expect(r.secondPass, isFalse);
        expect(r.confidence, GuidedConfidence.certain);
      });
    });

    test('a single line', () {
      const line = 'يَا لَيْتَنِي فِيهَا جَذَعْ';
      final base = TashkeelClass.split(line).base;
      final probs = rowsOf(line);
      final r = GuidedDiacritizer.analyze(base, '', probs);
      final best = r.best!;
      expect(best.meter.name, 'الرجز');
      expect(best.form.name, 'منهوك');
      expect(best.ajuz, isEmpty);
      expect(best.depth, 0);
      expect(classesOf(best.sadr), classesOf(line));
      // A row for the space after the line is allowed, and changes nothing.
      final withSpace = GuidedDiacritizer.analyze(base, '', [
        ...probs,
        peaked(TashkeelClass.none),
      ]);
      expect(withSpace, r);
    });

    group('the cap on readings', () {
      // Forty letters a half scan in no meter, whatever their marks.
      final half = 'ب' * 40;
      final probs = [for (var i = 0; i < 81; i++) uniform];

      test('is respected for each half', () {
        const settings = GuidedSettings(cap: 30, rescuePower: null);
        final r = GuidedDiacritizer.analyze(
          half,
          half,
          probs,
          settings: settings,
        );
        expect(r.confidence, GuidedConfidence.none);
        expect(r.readingsTried, 2 * 30);
      });

      test('of a single line too', () {
        const settings = GuidedSettings(cap: 25, rescuePower: null);
        final r = GuidedDiacritizer.analyze(
          half,
          '',
          probs.sublist(0, 40),
          settings: settings,
        );
        expect(r.confidence, GuidedConfidence.none);
        expect(r.readingsTried, 25);
      });

      test('at its standard 2,000 per half, and 6,000 in the second pass', () {
        const standard = GuidedSettings.standard;
        final first = GuidedDiacritizer.analyze(
          half,
          half,
          probs,
          settings: const GuidedSettings(rescuePower: null),
        );
        expect(first.confidence, GuidedConfidence.none);
        expect(first.readingsTried, 2 * standard.cap);
        expect(standard.cap, 2000);

        final r = GuidedDiacritizer.analyze(half, half, probs);
        expect(r.confidence, GuidedConfidence.none);
        expect(r.secondPass, isTrue);
        expect(r.readingsTried, 2 * standard.cap + 2 * standard.rescueCap);
        expect(standard.rescueCap, 6000);
      });
    });

    test('the same input gives the same output', () {
      // Less certain rows, so that there is something to choose.
      final v = verseOf(qifaSadr, qifaAjuz, 0.55);
      final random = math.Random(3);
      final probs = [
        for (final row in v.probs)
          [for (final p in row) p * (0.8 + 0.4 * random.nextDouble())],
      ];
      final first = GuidedDiacritizer.analyze(v.sadr, v.ajuz, probs);
      expect(first.meters, isNotEmpty);
      GuidedDiacritizer.analyze('من', 'لا', [
        for (var i = 0; i < 5; i++) uniform,
      ]);
      final second = GuidedDiacritizer.analyze(v.sadr, v.ajuz, probs);
      expect(second, first);
      expect(second.hashCode, first.hashCode);
      expect(second.toString(), first.toString());
    });

    test('the results cannot be changed', () {
      final v = verseOf(qifaSadr, qifaAjuz);
      final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
      expect(() => r.meters.clear(), throwsUnsupportedError);
    });

    test('a probability that is NaN, infinite or negative is refused', () {
      final v = verseOf(qifaSadr, qifaAjuz);
      for (final bad in [
        double.nan,
        double.infinity,
        double.negativeInfinity,
        -0.1,
      ]) {
        final probs = [...v.probs];
        probs[3] = [...probs[3]]..[1] = bad;
        expect(
          () => GuidedDiacritizer.analyze(v.sadr, v.ajuz, probs),
          throwsArgumentError,
          reason: '$bad',
        );
      }
    });

    test('the margin and the confidence, case by case, on set A', () {
      final fixture = jsonDecode(
        File('test/fixtures/guided_set_a.json').readAsStringSync(),
      ) as Map;
      final seen = <String>{};
      for (final v in (fixture['verses'] as List).cast<Map>()) {
        final probs = [
          for (final row in v['probs'] as List)
            [for (final p in row as List) (p as num).toDouble()],
        ];
        final r = GuidedDiacritizer.analyze(
          v['sadr'] as String,
          v['ajuz'] as String,
          probs,
          // The first pass alone: set A then has all three cases.
          settings: const GuidedSettings(rescuePower: null),
        );
        final margin = r.margin;
        switch (r.meters.length) {
          case 0:
            seen.add('none');
            expect(r.confidence, GuidedConfidence.none);
            expect(margin, isNull);
          case 1:
            seen.add('one');
            expect(r.confidence, GuidedConfidence.certain);
            expect(margin, double.infinity);
          default:
            seen.add('several');
            expect(margin!.isFinite, isTrue);
            expect(margin, r.meters[0].score - r.meters[1].score);
            expect(margin, greaterThanOrEqualTo(0));
            expect(
              r.confidence,
              margin >= 6 ? GuidedConfidence.certain : GuidedConfidence.likely,
            );
        }
        expect(margin?.isNaN ?? false, isFalse);
      }
      // Set A has all three cases.
      expect(seen, {'none', 'one', 'several'});
    });

    test('rows that do not fit the text are refused', () {
      final v = verseOf(qifaSadr, qifaAjuz);
      expect(
        () => GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs.sublist(1)),
        throwsArgumentError,
      );
      expect(
        () => GuidedDiacritizer.analyze(v.sadr, v.ajuz, [
          ...v.probs.sublist(1),
          [0.5, 0.5],
        ]),
        throwsArgumentError,
      );
      // A row for a space is allowed after a single line only.
      expect(
        () => GuidedDiacritizer.analyze(v.sadr, v.ajuz, [
          ...v.probs,
          peaked(TashkeelClass.none),
        ]),
        throwsArgumentError,
      );
    });
  });
}
