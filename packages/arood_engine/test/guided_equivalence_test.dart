// The port of the search against its reference implementation.
//
// test/fixtures/guided_set_a.json holds the 69 verses of set A (the verses of
// these tests and the sixteen mnemonics) with the probabilities a diacritizer
// gave the marks of their letters once the marks were taken away, and what
// the reference implementation of the search chose from those same
// probabilities. The port must choose the same when it is run as the
// reference was (GuidedSettings.reference). The standard settings (readings
// of ambiguous spelling, every letter decided, a second pass) decide set A
// the same way, but for the two verses named below.
import 'dart:convert';
import 'dart:io';

import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

class FixtureVerse {
  FixtureVerse(Map<String, Object?> json)
    : source = json['source']! as String,
      meter = json['meter']! as String,
      sadrText = json['sadrText']! as String,
      ajuzText = json['ajuzText']! as String,
      sadr = json['sadr']! as String,
      ajuz = json['ajuz']! as String,
      probs = [
        for (final row in json['probs']! as List)
          [for (final p in row as List) (p as num).toDouble()],
      ],
      spike = json['spike']! as Map<String, Object?>;

  final String source;
  final String meter;
  final String sadrText;
  final String ajuzText;
  final String sadr;
  final String ajuz;
  final List<List<double>> probs;
  final Map<String, Object?> spike;

  String? get spikeMeter => spike['meter'] as String?;
  String get spikeConfidence => spike['confidence']! as String;
  List<String> get spikeTop2 => (spike['top2']! as List).cast<String>();
  double? get spikeMargin => (spike['margin'] as num?)?.toDouble();
  int? get spikeDepth => spike['depth'] as int?;
  int get spikeTried => spike['tried']! as int;
}

final Map<String, Object?> fixture = jsonDecode(
  File('test/fixtures/guided_set_a.json').readAsStringSync(),
) as Map<String, Object?>;

final List<FixtureVerse> verses = [
  for (final v in fixture['verses']! as List)
    FixtureVerse(v as Map<String, Object?>),
];

void main() {
  final results = <GuidedResult>[];
  setUpAll(() {
    for (final v in verses) {
      results.add(
        GuidedDiacritizer.analyze(
          v.sadr,
          v.ajuz,
          v.probs,
          settings: GuidedSettings.reference,
        ),
      );
    }
  });

  test('the fixture is set A, with the classes and settings of the port', () {
    expect(verses, hasLength(69));
    expect(fixture['classes'], [for (final c in TashkeelClass.values) c.marks]);
    const s = GuidedSettings.standard;
    expect(fixture['settings'], {
      'groupsPerLetter': s.groupsPerLetter,
      'threshold': s.threshold,
      'cap': s.cap,
      'candidates': s.candidates,
      'batch': s.batch,
      'alpha': s.alpha,
      'beta': s.beta,
      'certainMargin': s.certainMargin,
    });
    for (final v in verses) {
      expect(
        v.probs,
        hasLength(v.sadr.length + (v.ajuz.isEmpty ? 0 : 1 + v.ajuz.length)),
      );
    }
  });

  test('the base texts are what TashkeelClass.split makes of the verses', () {
    for (final v in verses) {
      expect(TashkeelClass.split(v.sadrText).base, v.sadr);
      expect(TashkeelClass.split(v.ajuzText).base, v.ajuz);
    }
  });

  group('the port chooses what the reference chose', () {
    for (final (n, v) in verses.indexed) {
      test('$n ${v.meter}: ${v.sadrText}', () {
        final r = results[n];
        expect(r.best?.meter.name, v.spikeMeter, reason: '$r');
        expect(r.confidence.name, v.spikeConfidence, reason: '$r');
        if (r.confidence == GuidedConfidence.likely) {
          expect(
            r.shortlist.map((m) => m.meter.name),
            v.spikeTop2,
            reason: '$r',
          );
        }
      });
    }
  });

  group('by the same search', () {
    for (final (n, v) in verses.indexed) {
      test('$n: depth, readings tried and margin', () {
        final r = results[n];
        expect(r.best?.depth, v.spikeDepth);
        expect(r.readingsTried, v.spikeTried);
        final margin = r.margin;
        if (margin == null || margin.isInfinite) {
          expect(v.spikeMargin, isNull);
        } else {
          expect(margin, closeTo(v.spikeMargin!, 1e-6));
        }
      });
    }
  });

  test('63 of the 69 meters are right, as with the reference', () {
    var right = 0;
    for (final (n, v) in verses.indexed) {
      if (results[n].best?.meter.name == v.meter) right++;
    }
    expect(right, 63);
    final spikeRight = verses.where((v) => v.spikeMeter == v.meter).length;
    expect(spikeRight, 63);
  });

  group('with the readings of ambiguous spelling (the standard settings)', () {
    final standard = <GuidedResult>[];
    setUpAll(() {
      for (final v in verses) {
        standard.add(GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs));
      }
    });

    test('set A is decided as the reference decided it, but for two '
        'verses, both for the better', () {
      final changed = <int, String>{};
      for (final (n, v) in verses.indexed) {
        final r = standard[n];
        expect(r.secondPass, isFalse, reason: v.source);
        final same =
            r.confidence.name == v.spikeConfidence &&
            [for (final m in r.shortlist) m.meter.name].join(' ') ==
                v.spikeTop2.join(' ');
        if (!same) {
          changed[n] =
              '${v.spikeConfidence} ${v.spikeTop2} -> '
              '${r.confidence.name} '
              '${[for (final m in r.shortlist) m.meter.name]}';
        }
      }
      expect(changed, {
        // The other meter was that of a reading that began a word on a
        // sakin letter.
        27: 'likely [السريع, الكامل] -> certain [السريع]',
        // No reading within reach scanned; without the readings that
        // cannot be, the true one is within reach.
        56: 'none [] -> certain [الوافر]',
      });
      expect(verses[27].meter, 'السريع');
      expect(verses[56].meter, 'الوافر');
    });

    test('the readings found scan in the meter they are given', () {
      for (final r in standard) {
        for (final m in r.meters) {
          expect(
            analyzeVerse(m.sadr, m.ajuz).candidates.map((c) => c.meter),
            contains(same(m.meter)),
            reason: '$m',
          );
        }
      }
    });
  });

  test('the readings found scan in the meter they are given', () {
    for (final r in results) {
      for (final m in r.meters) {
        final analysis = analyzeVerse(m.sadr, m.ajuz);
        expect(
          analysis.candidates.map((c) => c.meter),
          contains(same(m.meter)),
          reason: '$m',
        );
      }
    }
  });
}
