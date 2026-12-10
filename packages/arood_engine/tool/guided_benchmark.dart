// Times GuidedDiacritizer.analyze on the verses of the set A fixture.
//
//   dart compile exe tool/guided_benchmark.dart -o guided_benchmark.exe
//   ./guided_benchmark.exe [test/fixtures/guided_set_a.json] [passes]
//
// One verse first builds the meter tables; then every verse is timed, for
// each pass. Prints the mean, median, p95 and max time per verse, and how
// many readings of the halves the search went through.
import 'dart:convert';
import 'dart:io';

import 'package:arood_engine/arood_engine.dart';

void main(List<String> args) {
  final path = args.isNotEmpty ? args[0] : 'test/fixtures/guided_set_a.json';
  final passes = args.length > 1 ? int.parse(args[1]) : 3;
  final fixture = jsonDecode(File(path).readAsStringSync()) as Map;
  final verses = [
    for (final v in fixture['verses'] as List)
      (
        sadr: v['sadr'] as String,
        ajuz: v['ajuz'] as String,
        probs: [
          for (final row in v['probs'] as List)
            [for (final p in row as List) (p as num).toDouble()],
        ],
      ),
  ];

  final warm = Stopwatch()..start();
  GuidedDiacritizer.analyze(verses[0].sadr, verses[0].ajuz, verses[0].probs);
  stdout.writeln(
    'first verse (builds the tables): ${warm.elapsedMilliseconds} ms',
  );

  final times = <double>[];
  final tried = <int>[];
  for (var pass = 0; pass < passes; pass++) {
    final passTimes = <double>[];
    for (final v in verses) {
      final watch = Stopwatch()..start();
      final result = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
      passTimes.add(watch.elapsedMicroseconds / 1000);
      if (pass == 0) tried.add(result.readingsTried);
    }
    stdout.writeln('pass ${pass + 1}: ${_summary(passTimes)}');
    times.addAll(passTimes);
  }
  stdout
    ..writeln('all ${times.length} runs: ${_summary(times)}')
    ..writeln(
      'readings tried per verse: mean '
      '${(tried.reduce((a, b) => a + b) / tried.length).toStringAsFixed(0)}, '
      'max ${tried.reduce((a, b) => a > b ? a : b)}',
    );
}

String _summary(List<double> ms) {
  final sorted = [...ms]..sort();
  double at(double q) => sorted[((sorted.length - 1) * q).round()];
  final mean = ms.reduce((a, b) => a + b) / ms.length;
  return 'mean ${mean.toStringAsFixed(1)} ms, median '
      '${at(0.5).toStringAsFixed(1)} ms, p95 ${at(0.95).toStringAsFixed(1)} ms, '
      'max ${sorted.last.toStringAsFixed(1)} ms';
}
