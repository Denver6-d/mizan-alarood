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
  // A letter changed: when the meter named is not the verse's, whether
  // another meter is strictly nearer, or the verse's meter ties with the
  // one named (and is among the meters the card lists with it).
  final split = <String, int>{};
  void count(String key) => split[key] = (split[key] ?? 0) + 1;
  var wordErrors = 0;
  var withTies = 0;
  var listed = 0;
  var mostListed = 0;
  var ownFirst = 0;
  var ownShown = 0;
  final perMeter = <String, int>{};
  final ownFirstIn = <String, int>{};
  for (final c in set.edits) {
    final analysis = analyzeHalf(c.text);
    final report = analysis.breakReport;
    if (report == null) {
      if (analysis.best!.meter.name == c.meter) continue;
      final tie = analysis.candidates.any((x) => x.meter.name == c.meter);
      count('sound in another meter, ${tie ? 'its own too' : 'not its own'}');
      continue;
    }
    if (!report.isFar) {
      wordErrors++;
      perMeter[c.meter!] = (perMeter[c.meter!] ?? 0) + 1;
      if (report.meter.name == c.meter) {
        ownFirst++;
        ownFirstIn[c.meter!] = (ownFirstIn[c.meter!] ?? 0) + 1;
      }
      // What the app shows: the first meter and three of those tied.
      if (report.meter.name == c.meter ||
          report.tied.take(3).any((m) => m.name == c.meter)) {
        ownShown++;
      }
      listed += report.tied.length;
      if (report.tied.isNotEmpty) withTies++;
      if (report.tied.length > mostListed) mostListed = report.tied.length;
    }
    if (report.meter.name == c.meter) continue;
    final verdict = report.isFar ? 'near no meter' : 'word error';
    final tie = report.tied.any((m) => m.name == c.meter);
    count(
      '$verdict, ${tie ? '(b) tied, listed' : '(a) another strictly nearer'}',
    );
  }
  final wrong = split.values.fold(0, (a, b) => a + b);
  stdout.writeln(
    '== a letter changed, not in the meter of the verse: $wrong of '
    '${set.edits.length} ==',
  );
  for (final key in split.keys.toList()..sort()) {
    stdout.writeln('$key: ${split[key]} (${_pct(split[key]!, wrong)})');
  }
  stdout
    ..writeln(
      'word errors with tied meters listed: $withTies of $wordErrors '
      '(${_pct(withTies, wordErrors)}); meters listed: '
      '${(listed / wordErrors).toStringAsFixed(2)} on average, '
      '$mostListed at most',
    )
    ..writeln(
      'word errors with the meter of the verse first: $ownFirst of '
      '$wordErrors (${_pct(ownFirst, wordErrors)}); first or among the '
      'three shown with it: $ownShown (${_pct(ownShown, wordErrors)})',
    );
  // Set A has about as many verses of each meter; poetry does not. The
  // same share, each meter weighed by how common it is.
  var weight = 0.0;
  var weighted = 0.0;
  for (final meter in meters) {
    final cases = perMeter[meter.name];
    if (cases == null) continue;
    weight += meterFrequency(meter);
    weighted += meterFrequency(meter) * (ownFirstIn[meter.name] ?? 0) / cases;
  }
  stdout
    ..writeln(
      'the same, each meter weighed by how common it is: '
      '${(100 * weighted / weight).toStringAsFixed(1)}%',
    )
    ..writeln();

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
