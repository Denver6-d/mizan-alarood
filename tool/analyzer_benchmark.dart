// Times the analyzer worker. Compile it ahead of time, as a release build of
// the app would be, and run it:
//
//   dart compile exe tool/analyzer_benchmark.dart -o analyzer_benchmark.exe
//   ./analyzer_benchmark.exe
import 'dart:io';
import 'dart:isolate';

import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:mizan_alarood/features/analyzer/result/analyzer_service.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';

/// A first half with a letter dropped, so that the verse fits no meter.
String _broken(String sadr) {
  final middle = sadr.length ~/ 2;
  final space = sadr.indexOf(' ', middle);
  return sadr.substring(0, middle) + sadr.substring(space);
}

String _ms(num microseconds) =>
    '${(microseconds / 1000).toStringAsFixed(2)} ms';

Future<void> main() async {
  final verses = engine.sampleVerses;
  final watch = Stopwatch()..start();

  final service = AnalyzerService()..start();
  final warmUp = await service.ready;
  stdout.writeln(
    'spawn + warm-up, until ready:   ${_ms(watch.elapsedMicroseconds)}',
  );
  stdout.writeln(
    '  of which the warm-up analysis: ${_ms(warmUp.inMicroseconds)}',
  );

  // The first request: a verse other than the one the worker warmed on.
  watch.reset();
  final first = await service.analyze(verses[5].sadr, verses[5].ajuz);
  stdout.writeln(
    'first request after warm-up:    ${_ms(watch.elapsedMicroseconds)}'
    '  (${first.headline})',
  );

  // Fifty requests, one after the other, over all the sample verses.
  final times = <int>[];
  for (var i = 0; i < 50; i++) {
    final verse = verses[i % verses.length];
    watch.reset();
    final view = await service.analyze(verse.sadr, verse.ajuz);
    times.add(watch.elapsedMicroseconds);
    if (view.headline != verse.meter) throw StateError('wrong: ${verse.sadr}');
  }
  times.sort();
  stdout.writeln(
    '50 requests, one at a time:     average '
    '${_ms(times.reduce((a, b) => a + b) / times.length)}, '
    'median ${_ms(times[25])}, min ${_ms(times.first)}, '
    'max ${_ms(times.last)}',
  );

  // Broken verses take the longer road: the search for the nearest meter.
  watch.reset();
  final broken = await service.analyze(_broken(verses[0].sadr), verses[0].ajuz);
  stdout.writeln(
    'first broken verse:             ${_ms(watch.elapsedMicroseconds)}'
    '  (${broken.headline})',
  );
  final brokenTimes = <int>[];
  for (var i = 0; i < 50; i++) {
    final verse = verses[i % verses.length];
    watch.reset();
    await service.analyze(_broken(verse.sadr), verse.ajuz);
    brokenTimes.add(watch.elapsedMicroseconds);
  }
  brokenTimes.sort();
  stdout.writeln(
    '50 broken verses:               average '
    '${_ms(brokenTimes.reduce((a, b) => a + b) / brokenTimes.length)}, '
    'max ${_ms(brokenTimes.last)}',
  );

  // Fifty at once.
  watch.reset();
  await Future.wait([
    for (var i = 0; i < 50; i++)
      service.analyze(
        verses[i % verses.length].sadr,
        verses[i % verses.length].ajuz,
      ),
  ]);
  stdout.writeln(
    '50 requests at once, in all:    ${_ms(watch.elapsedMicroseconds)}',
  );
  await service.dispose();

  // For comparison: a new isolate for every request.
  final fresh = <int>[];
  for (var i = 0; i < 10; i++) {
    final verse = verses[i];
    watch.reset();
    await Isolate.run(() => analyzeToView(verse.sadr, verse.ajuz));
    fresh.add(watch.elapsedMicroseconds);
  }
  stdout.writeln(
    'a new isolate per request:      average '
    '${_ms(fresh.reduce((a, b) => a + b) / fresh.length)}',
  );
}
