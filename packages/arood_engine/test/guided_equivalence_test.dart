// The port of the search against its reference implementation.
//
// test/fixtures/guided_set_a.json holds the 69 verses of set A (the verses of
// these tests and the sixteen mnemonics) with the probabilities a diacritizer
// gave the marks of their letters once the marks were taken away, and what
// the reference implementation of the search chose from those same
// probabilities. The port must choose the same when it is run as the
// reference was (GuidedSettings.reference); the readings of ambiguous
// spelling that the standard settings add must change none of its decisions.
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

    test('no decision of set A changes: the same meters, in the same '
        'order, as sure', () {
      for (final (n, v) in verses.indexed) {
        // What the first pass leaves with no meter is the second pass's.
        if (v.spikeConfidence == 'none') continue;
        final r = standard[n];
        expect(r.secondPass, isFalse, reason: v.source);
        expect(r.confidence.name, v.spikeConfidence, reason: v.source);
        expect(
          [for (final m in r.shortlist) m.meter.name],
          v.spikeTop2,
          reason: v.source,
        );
      }
    });

    test('the one verse the first pass finds no meter for is found its '
        'own by the second, as likely', () {
      final none = [
        for (final (n, v) in verses.indexed)
          if (v.spikeConfidence == 'none') n,
      ];
      expect(none, hasLength(1));
      final v = verses[none.single];
      final r = standard[none.single];
      expect(results[none.single].confidence, GuidedConfidence.none);
      expect(r.secondPass, isTrue);
      expect(r.confidence, GuidedConfidence.likely);
      expect(r.best!.meter.name, v.meter);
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
