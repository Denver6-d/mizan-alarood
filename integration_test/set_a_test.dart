// The real model on the device, on the 69 verses of set A typed without
// marks, on the same verses typed the casual way (a bare alif for a hamza,
// ه for a final ة, ي for a final ى) and on a verse only the second search
// can read: how long it takes to load, to run, and to run with the guided
// search after it; whether it chooses what the reference chose; what the
// second search costs the verses that need it; and, for verses of set A
// marked in full with the marks of one word wrong, how long the repair of
// the marks takes and what it finds.
//
// Run on a phone, in profile mode so that the timings are those of a
// release build:
//
//   flutter drive --profile -d <device> \
//     --driver=test_driver/integration_test.dart \
//     --target=integration_test/set_a_test.dart
//
// flutter drive finds the app by the line the Dart VM prints to the system
// log at start. A phone that keeps app logs under error level out of logcat
// (persist.log.tag = E, as some Honor and Huawei phones do) hides that line,
// and the drive waits forever. Let the tag through first; it lasts until the
// phone restarts:
//
//   adb shell setprop log.tag.flutter V
//
// The profile build is another app than the release one
// (com.zulfiqarhashim.mizanalarood.dev, «ميزان (تطوير)»): the run installs
// beside the release build and leaves it and its data alone.
//
// Keep the screen on for the run (a long screen timeout, or adb shell svc
// power stayon true on a charger): an app in the background is given no
// time to draw.
//
// The model runs in a worker isolate, so that each verse can be given a
// timeout and the screen can show the progress; no step waits for a frame.
// Each verse prints a line (SHAKKALA clean n/69 ...); the figures are
// printed at the end and written by the driver to build/set_a_timings.json.
import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:arood_engine/arood_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/features/analyzer/result/analyzer_service.dart';
import 'package:mizan_alarood/features/analyzer/suggest/repair.dart';
import 'package:mizan_alarood/features/analyzer/suggest/shakkala.dart';
import 'package:mizan_alarood/features/analyzer/suggest/shakkala_model.dart';
import 'package:mizan_alarood/features/analyzer/suggest/suggestion.dart';

import 'set_a.dart';

/// How long a verse may take before the test gives up on it.
const Duration verseTimeout = Duration(seconds: 30);

/// A verse typed with a bare alif for a hamza (اصبحت), whose meter was once
/// out of reach.
const kafkif = (
  sadr: 'كفكف دموعك وانسحب يا عنترة',
  ajuz: 'فدموع عبلة اصبحت مستعمرة',
  meter: 'الكامل',
);

/// How long opening the model may take.
const Duration loadTimeout = Duration(seconds: 120);

/// Runs the model and keeps how long its last run took.
class TimedDiacritizer implements Diacritizer {
  TimedDiacritizer(this.model);

  final Diacritizer model;
  int lastMicroseconds = 0;
  List<List<double>> lastRows = const [];

  @override
  List<List<double>> classProbabilities(String line) {
    final watch = Stopwatch()..start();
    final rows = model.classProbabilities(line);
    lastMicroseconds = watch.elapsedMicroseconds;
    lastRows = rows;
    return rows;
  }
}

/// The worker: opens the model from the bytes it is given, says how long
/// that took, then answers each verse with its timings and its result.
void timingWorker((SendPort, TransferableTypedData) setup) {
  final (replies, bytes) = setup;
  final requests = ReceivePort();
  final watch = Stopwatch()..start();
  final model = TimedDiacritizer(
    ShakkalaModel.fromBytes(bytes.materialize().asUint8List()),
  );
  replies.send((requests.sendPort, watch.elapsedMicroseconds));
  requests.listen((message) {
    if (message is! (String, String, String)) {
      requests.close();
      return;
    }
    final (what, sadr, ajuz) = message;
    final total = Stopwatch()..start();
    if (what == 'repair') {
      // A verse marked in full that does not scan: the repair of its marks.
      final r = repairMarks(model, sadr, ajuz);
      replies.send((
        model.lastMicroseconds,
        total.elapsedMicroseconds,
        r.found ? 'repaired ${r.wordCount}' : 'none',
        r.found ? r.meter : null,
        false,
      ));
      return;
    }
    final s = suggestTashkeel(model, sadr, ajuz);
    final totalMicroseconds = total.elapsedMicroseconds;
    // Whether the verse needed the second search: the first one alone, on
    // the same probabilities, finds nothing. (Not timed.)
    final first = GuidedDiacritizer.analyze(
      sadr,
      ajuz,
      model.lastRows,
      settings: const GuidedSettings(rescuePower: null),
    );
    replies.send((
      model.lastMicroseconds,
      totalMicroseconds,
      confidenceOf(s.state),
      s.found ? s.readings.first.meter : null,
      first.confidence == GuidedConfidence.none,
    ));
  });
}

String confidenceOf(SuggestionState state) => switch (state) {
  SuggestionState.certain => 'certain',
  SuggestionState.likely => 'likely',
  SuggestionState.none || SuggestionState.unavailable => 'none',
};

Future<Uint8List> loadModelBytes() async {
  final data = await rootBundle.load(Shakkala.asset);
  return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

double ms(int microseconds) => microseconds / 1000;

Map<String, double> stats(List<int> microseconds) {
  final sorted = [for (final t in microseconds) ms(t)]..sort();
  final mean = sorted.reduce((a, b) => a + b) / sorted.length;
  double at(double q) => sorted[((sorted.length - 1) * q).round()];
  return {'mean': mean, 'p50': at(0.5), 'p95': at(0.95), 'max': sorted.last};
}

void report(String line) {
  // ignore: avoid_print
  print('SHAKKALA $line');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('the model on set A, clean and casual', () async {
    // What the phone shows while the test runs. It is drawn when the phone
    // draws, and nothing waits for it: with the screen off there are no
    // frames, and the run goes on.
    final progress = ValueNotifier('Loading the model…');
    runApp(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFFFFFFFF),
          child: Center(
            child: ValueListenableBuilder<String>(
              valueListenable: progress,
              builder: (context, text, _) => Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF000000), fontSize: 20),
              ),
            ),
          ),
        ),
      ),
    );
    void show(String text) {
      report(text);
      progress.value = text;
    }

    final rssBefore = ProcessInfo.currentRss;

    // First load: the asset, then the interpreter (in the worker).
    final load = Stopwatch()..start();
    final bytes = await loadModelBytes();
    final assetMicroseconds = load.elapsedMicroseconds;
    final replies = ReceivePort();
    final answers = StreamIterator(replies);
    final worker = await Isolate.spawn(timingWorker, (
      replies.sendPort,
      TransferableTypedData.fromList([bytes]),
    ));
    addTearDown(() {
      worker.kill(priority: Isolate.immediate);
      replies.close();
    });
    Future<Object?> next(Duration timeout, String what) async {
      final more = await answers.moveNext().timeout(
        timeout,
        onTimeout: () => fail('$what took more than $timeout'),
      );
      if (!more) fail('the worker stopped during $what');
      return answers.current;
    }

    final (requests, sessionMicroseconds) =
        await next(loadTimeout, 'loading the model') as (SendPort, int);
    final firstLoad = load.elapsedMicroseconds;
    final rssLoaded = ProcessInfo.currentRss;
    show(
      'model loaded in ${ms(firstLoad).round()} ms '
      '(asset ${ms(assetMicroseconds).round()} ms, '
      'interpreter ${ms(sessionMicroseconds).round()} ms)',
    );

    // The first run, on its own: the runtime prepares itself on it.
    requests.send(('suggest', setA[0].sadr, setA[0].ajuz));
    final (firstInference, _, _, _, _) = await next(
      verseTimeout,
      'the first run',
    ) as (int, int, String, String?, bool);

    final modelTimes = <int>[];
    final searchTimes = <int>[];
    // The total time of every verse, by whether it needed the second
    // search, and the slowest of all.
    final firstPass = <int>[];
    final secondPass = <int>[];
    var slowest = (label: '', total: 0, second: false);
    Future<(String, String?)> run(
      String label,
      String sadr,
      String ajuz,
    ) async {
      requests.send(('suggest', sadr, ajuz));
      final (model, total, confidence, meter, second) =
          await next(verseTimeout, label) as (int, int, String, String?, bool);
      modelTimes.add(model);
      searchTimes.add(total - model);
      (second ? secondPass : firstPass).add(total);
      if (total > slowest.total) {
        slowest = (
          label: '$label: $sadr / $ajuz',
          total: total,
          second: second,
        );
      }
      show(
        '$label: model ${ms(model).round()} ms, total ${ms(total).round()} '
        'ms${second ? ' (second search)' : ''}, $confidence ${meter ?? '-'}',
      );
      return (confidence, meter);
    }

    // Set A, typed without marks: against the reference.
    final mismatches = <String>[];
    var rightMeter = 0;
    for (final (n, v) in setA.indexed) {
      final (confidence, meter) = await run(
        'clean ${n + 1}/${setA.length}',
        v.sadr,
        v.ajuz,
      );
      if (meter == v.meter) rightMeter++;
      // A verse the reference found no meter for may be read now; and a
      // likely answer may have become certain, its first meter the same.
      final agrees = v.confidence == 'none'
          ? meter == null || meter == v.meter
          : meter == v.spikeMeter &&
                (confidence == v.confidence ||
                    (v.confidence == 'likely' && confidence == 'certain'));
      if (!agrees) {
        mismatches.add(
          '${n + 1}: $confidence $meter, reference '
          '${v.confidence} ${v.spikeMeter}',
        );
      }
    }

    // Set A, typed the casual way: against the true meters.
    var casualRight = 0;
    var casualNone = 0;
    for (final (n, v) in setA.indexed) {
      final (confidence, meter) = await run(
        'casual ${n + 1}/${setA.length}',
        v.casualSadr,
        v.casualAjuz,
      );
      if (meter == v.meter) casualRight++;
      if (confidence == 'none') casualNone++;
    }

    // A verse that was once out of reach.
    final (kafkifConfidence, kafkifMeter) = await run(
      'kafkif',
      kafkif.sadr,
      kafkif.ajuz,
    );

    // Verses marked in full with the marks of one word wrong: the model,
    // then the search for the fewest words to mark otherwise.
    final repairTotals = <int>[];
    final repairSearch = <int>[];
    var repaired = 0;
    var repairedToMeter = 0;
    var slowestRepair = (label: '', total: 0);
    for (final (n, v) in markErrors.indexed) {
      requests.send(('repair', v.sadr, v.ajuz));
      final (model, total, outcome, meter, _) = await next(
        verseTimeout,
        'marks ${n + 1}',
      ) as (int, int, String, String?, bool);
      repairTotals.add(total);
      repairSearch.add(total - model);
      if (meter != null) repaired++;
      if (meter == setA[v.verse].meter) repairedToMeter++;
      if (total > slowestRepair.total) {
        slowestRepair = (label: '${v.sadr} / ${v.ajuz}', total: total);
      }
      show(
        'marks ${n + 1}/${markErrors.length}: model ${ms(model).round()} ms, '
        'total ${ms(total).round()} ms, $outcome ${meter ?? '-'}',
      );
    }
    requests.send(null);

    // The same through the analyzer's worker, as the app runs it: the first
    // suggestion loads the model in that worker.
    final service = AnalyzerService(loadModel: loadModelBytes);
    addTearDown(service.dispose);
    service.start();
    await service.ready.timeout(loadTimeout);
    final cold = Stopwatch()..start();
    await service.suggest(setA[1].sadr, setA[1].ajuz).timeout(loadTimeout);
    final workerFirst = cold.elapsedMicroseconds;
    show('app worker: first suggestion ${ms(workerFirst).round()} ms');
    final workerTimes = <int>[];
    for (final (n, v) in setA.indexed) {
      final watch = Stopwatch()..start();
      await service.suggest(v.sadr, v.ajuz).timeout(verseTimeout);
      workerTimes.add(watch.elapsedMicroseconds);
      if ((n + 1) % 10 == 0 || n + 1 == setA.length) {
        show('app worker: ${n + 1}/${setA.length}');
      }
    }

    final results = <String, Object?>{
      'verses': setA.length,
      'assetMs': ms(assetMicroseconds),
      'sessionMs': ms(sessionMicroseconds),
      'firstLoadMs': ms(firstLoad),
      'firstInferenceMs': ms(firstInference),
      'model': stats(modelTimes),
      'search': stats(searchTimes),
      'totalFirstPass': {'verses': firstPass.length, ...stats(firstPass)},
      'totalSecondPass': {
        'verses': secondPass.length,
        if (secondPass.isNotEmpty) ...stats(secondPass),
      },
      'slowest': {
        'verse': slowest.label,
        'ms': ms(slowest.total),
        'secondPass': slowest.second,
      },
      'workerFirstSuggestionMs': ms(workerFirst),
      'workerSuggestion': stats(workerTimes),
      'rssBeforeMb': rssBefore / (1 << 20),
      'rssAfterLoadMb': rssLoaded / (1 << 20),
      'maxRssMb': ProcessInfo.maxRss / (1 << 20),
      'rightMeter': rightMeter,
      'mismatchesWithReference': mismatches,
      'markErrors': {
        'verses': markErrors.length,
        'repaired': repaired,
        'repairedToTheMeter': repairedToMeter,
        'total': stats(repairTotals),
        'search': stats(repairSearch),
        'slowest': {
          'verse': slowestRepair.label,
          'ms': ms(slowestRepair.total),
        },
      },
      'casualRightMeter': casualRight,
      'casualNone': casualNone,
      'kafkif': '$kafkifConfidence $kafkifMeter',
    };
    binding.reportData = results;
    for (final MapEntry(:key, :value) in results.entries) {
      report('$key: $value');
    }
    show('done: ${mismatches.length} differ from the reference');

    // The device gives what the reference gave, but for a close call that
    // the rounding of another processor may tip.
    expect(mismatches.length, lessThanOrEqualTo(2), reason: '$mismatches');
    // 58 of the 69 on the machine the rules were measured on.
    expect(casualRight, greaterThanOrEqualTo(56));
    expect(kafkifMeter, kafkif.meter);
    // 96% at the calibration, 93% to the meter of the verse.
    expect(repaired / markErrors.length, greaterThanOrEqualTo(0.9));
    expect(repairedToMeter / markErrors.length, greaterThanOrEqualTo(0.85));
    expect(kafkifConfidence, isNot('none'));
  }, timeout: const Timeout(Duration(minutes: 15)));
}
