// The calibration of the analysis of one half (analyzeHalf), on set A.
//
//     dart run tool/half_calibration.dart
//
// Each half of each verse of set A is weighed on its own: how often its
// meter comes first, and how often it is among the meters found. Then the
// four verdicts on the halves of the cases of test/fixtures/
// verdict_set_a.json (the marks of a word or two changed; a letter added,
// dropped or replaced) and on short prose, as the app gives them: sound;
// an error in the marks (a repair found with the diacritizer's
// probabilities); an error in the words (near a meter); near no meter.
import 'dart:convert';
import 'dart:io';

import 'package:arood_engine/arood_engine.dart';

import '../test/half_cases.dart';

void main() {
  final set = HalfSet.load();

  stdout.writeln('== The halves of set A, sound ==');
  var first = 0;
  var found = 0;
  var asRole = 0;
  final misses = <String>[];
  for (final h in set.sound) {
    final analysis = analyzeHalf(h.text);
    if (analysis.best?.meter.name == h.meter) {
      first++;
    } else {
      misses.add('  ${h.meter} ${h.role.name}: ${analysis.best} — ${h.text}');
    }
    if (analysis.candidates.any((c) => c.meter.name == h.meter)) found++;
    final meter = meters.firstWhere((m) => m.name == h.meter);
    if (analysis.rolesIn(meter).contains(h.role)) asRole++;
  }
  final n = set.sound.length;
  stdout
    ..writeln('halves: $n')
    ..writeln('its meter first: $first (${_pct(first, n)})')
    ..writeln('its meter found: $found (${_pct(found, n)})')
    ..writeln(
      'found as the half it is (sadr/ajuz): $asRole (${_pct(asRole, n)})',
    )
    ..writeln('not first:')
    ..writeAll(misses, '\n')
    ..writeln();

  for (final (title, cases) in [
    ('marks of a word or two changed', set.marks),
    ('a letter added, dropped or replaced', set.edits),
    ('short prose', set.prose),
  ]) {
    final counts = <HalfVerdict, int>{};
    var sameMeter = 0;
    for (final c in cases) {
      final v = halfVerdictOf(c.text, c.probs);
      counts[v.verdict] = (counts[v.verdict] ?? 0) + 1;
      if (v.meter == c.meter) sameMeter++;
    }
    stdout.writeln('== $title: ${cases.length} halves ==');
    for (final verdict in HalfVerdict.values) {
      final count = counts[verdict] ?? 0;
      stdout.writeln('${verdict.name}: $count (${_pct(count, cases.length)})');
    }
    if (cases.first.meter != null) {
      stdout.writeln(
        'in the meter of the verse (sound, repaired or nearest): '
        '$sameMeter (${_pct(sameMeter, cases.length)})',
      );
    }
    stdout.writeln();
  }
  // The halves typed without their marks: the guided search, given the
  // diacritizer's probabilities.
  var right = 0;
  var scans = 0;
  final confidence = <GuidedConfidence, int>{};
  for (final h in set.sound) {
    final base = TashkeelClass.split(h.text).base;
    final result = GuidedDiacritizer.analyze(base, '', h.probs!, oneHalf: true);
    confidence[result.confidence] = (confidence[result.confidence] ?? 0) + 1;
    final best = result.best;
    if (best == null) continue;
    scans++;
    if (best.meter.name == h.meter) right++;
  }
  stdout
    ..writeln('== The halves of set A without their marks: $n ==')
    ..writeln('a reading that scans: $scans (${_pct(scans, n)})')
    ..writeln('in the meter of the verse: $right (${_pct(right, n)})');
  for (final c in GuidedConfidence.values) {
    final count = confidence[c] ?? 0;
    stdout.writeln('${c.name}: $count (${_pct(count, n)})');
  }
  stdout
    ..writeln()
    ..writeln(
      jsonEncode({
        'nearHalfDistance': MeterBreak.nearHalfDistance,
        'maxWords': RepairSettings.standard.maxWords,
      }),
    );
}

String _pct(int count, int total) =>
    '${(100 * count / total).toStringAsFixed(1)}%';
