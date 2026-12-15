/// Analyzes verses in one long-lived isolate, off the UI thread, and
/// suggests a diacritization for those typed without their marks.
///
/// Pure Dart: nothing here depends on Flutter. The bytes of the model come
/// from a loader the app gives, called the first time a suggestion is asked.
library;

import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import '../suggest/repair.dart';
import '../suggest/shakkala.dart';
import '../suggest/suggest_worker.dart';
import '../suggest/suggestion.dart';
import '../verse_text.dart';
import 'result_mapper.dart';
import 'result_models.dart';

/// Analyzes a verse and gives back what the result screen shows.
///
/// It runs in the worker, so it has to be a top-level or a static function.
///
/// [meter] is the meter to show the verse in when it scans in several.
/// With [half], [sadr] is one half weighed on its own ([ajuz] empty).
typedef AnalysisFunction = AnalysisView Function(
  String sadr,
  String ajuz,
  String? meter,
  bool half,
);

/// Suggests a diacritization of a verse. Runs in the worker, like
/// [AnalysisFunction]; [modelBytes] is given with the first request only.
typedef SuggestionFunction = SuggestionView Function(
  String sadr,
  String ajuz,
  Uint8List? modelBytes,
  bool half,
);

/// Looks for a repair of the marks of a verse that does not scan. Runs in
/// the worker, with the model, as [SuggestionFunction] does.
typedef RepairFunction = RepairView Function(
  String sadr,
  String ajuz,
  Uint8List? modelBytes,
  bool half,
);

/// Gives the bytes of the model. Runs where the app runs, not in the worker.
typedef ModelLoader = Future<Uint8List> Function();

/// What the app asks its analyses from.
abstract interface class Analyzer {
  /// Gets ready to serve. Calling it again does nothing.
  void start();

  /// Completes when it serves without a wait; with an error if it could
  /// not get ready.
  Future<void> get ready;

  /// The analysis of a verse; shown in [meter] if it scans in it. With
  /// [half], [sadr] is one half weighed on its own and [ajuz] is empty.
  Future<AnalysisView> analyze(
    String sadr,
    String ajuz, {
    String? meter,
    bool half = false,
  });

  /// A diacritization of a verse (of one half, with [half]) typed without
  /// (all) its marks, found by the model and the guided search. The model
  /// is loaded the first time.
  Future<SuggestionView> suggest(String sadr, String ajuz, {bool half = false});

  /// A repair of the marks of a verse (of one half, with [half]) that is
  /// marked in full and does not scan, found by the model and the engine.
  /// The model is loaded the first time, as for [suggest].
  Future<RepairView> repair(String sadr, String ajuz, {bool half = false});

  /// Stops serving, for good.
  Future<void> dispose();
}

/// An analysis that did not come back: the engine threw, or the worker is
/// gone.
class AnalyzerException implements Exception {
  const AnalyzerException(this.message);

  final String message;

  @override
  String toString() => 'AnalyzerException: $message';
}

/// Serves analyses from one worker isolate.
///
/// The worker is spawned by [start], or by the first request if that comes
/// sooner. It warms itself by analyzing one verse, which builds the tables
/// of the engine, and from then on answers each request in turn. A request
/// made before the worker is ready waits in a queue. A request that throws
/// fails on its own and leaves the worker serving.
///
/// The model is not touched until the first [suggest]: then [loadModel] is
/// called, once, and its bytes go to the worker with that request.
class AnalyzerService implements Analyzer {
  AnalyzerService({
    this.analysis = analyzeToView,
    this.suggestion = suggestWithModel,
    this.repairing = repairWithModel,
    this.loadModel,
    VerseText? warmUpVerse,
  }) : _warmUpVerse = warmUpVerse ?? ResultMapper.warmUpVerse;

  /// What the worker runs for each analysis.
  final AnalysisFunction analysis;

  /// What the worker runs for each suggestion.
  final SuggestionFunction suggestion;

  /// What the worker runs for each repair.
  final RepairFunction repairing;

  /// Where the bytes of the model come from; with none, nothing is
  /// suggested.
  final ModelLoader? loadModel;

  final VerseText _warmUpVerse;

  /// The requests that wait for an answer, by their id.
  final Map<int, Completer<Object?>> _pending = {};

  /// The requests made before the worker was ready, in order.
  final List<_Message> _queue = [];

  final Completer<void> _exited = Completer<void>();
  Completer<Duration> _ready = Completer<Duration>();

  ReceivePort? _replies;
  Isolate? _isolate;
  SendPort? _worker;
  int _nextId = 0;
  bool _disposed = false;

  /// The bytes of the model, once asked for.
  Future<Uint8List>? _modelBytes;

  /// Whether the worker of now has been given the model.
  bool _modelSent = false;

  /// Whether the worker is warm and serving.
  bool get isReady => _worker != null;

  /// Completes when the worker is warm, with the time the warm-up analysis
  /// took in it.
  @override
  Future<Duration> get ready => _ready.future;

  /// The requests that have no answer yet.
  int get pendingCount => _pending.length;

  @override
  void start() {
    if (_disposed || _replies != null) return;
    final replies = ReceivePort('analyzer replies');
    _replies = replies;
    replies.listen(_onMessage);
    Isolate.spawn(
      _workerMain,
      _Setup(
        replies.sendPort,
        analysis,
        suggestion,
        repairing,
        _warmUpVerse.sadr,
        _warmUpVerse.ajuz,
      ),
      onExit: replies.sendPort,
      debugName: 'analyzer',
    ).then(
      (isolate) {
        if (_disposed) {
          // Disposed while it was being spawned: its exit closes the port.
          isolate.kill(priority: Isolate.immediate);
        } else {
          _isolate = isolate;
        }
      },
      onError: (Object error) {
        if (_disposed) {
          _finishDispose();
        } else {
          _workerLost('The analyzer could not be started: $error');
        }
      },
    );
  }

  @override
  Future<AnalysisView> analyze(
    String sadr,
    String ajuz, {
    String? meter,
    bool half = false,
  }) async =>
      (await _send((id) => _Request(id, sadr, ajuz, meter, half)))
          as AnalysisView;

  @override
  Future<SuggestionView> suggest(
    String sadr,
    String ajuz, {
    bool half = false,
  }) async =>
      await _withModel(
        sadr,
        ajuz,
        (id, model) => _SuggestRequest(id, sadr, ajuz, model, half),
      ) as SuggestionView? ??
      const SuggestionView.unavailable();

  @override
  Future<RepairView> repair(
    String sadr,
    String ajuz, {
    bool half = false,
  }) async =>
      await _withModel(
        sadr,
        ajuz,
        (id, model) => _RepairRequest(id, sadr, ajuz, model, half),
      ) as RepairView? ??
      const RepairView.none();

  /// Sends a request that needs the model, with the model when the worker
  /// has not been given it yet. Null when the verse is too long for the
  /// model, or there is no model: nothing is sent, and nothing loaded.
  Future<Object?> _withModel(
    String sadr,
    String ajuz,
    _Message Function(int id, TransferableTypedData? model) make,
  ) async {
    if (_disposed) {
      throw const AnalyzerException('The analyzer is closed.');
    }
    if (suggestionLine(sadr, ajuz).length > Shakkala.maxLength) return null;
    final loader = loadModel;
    if (loader == null) return null;
    TransferableTypedData? model;
    if (!_modelSent) {
      final Uint8List bytes;
      try {
        bytes = await (_modelBytes ??= loader());
      } catch (_) {
        _modelBytes = null;
        rethrow;
      }
      if (!_modelSent) {
        model = TransferableTypedData.fromList([bytes]);
        _modelSent = true;
      }
    }
    return _send((id) => make(id, model));
  }

  Future<Object?> _send(_Message Function(int id) make) {
    if (_disposed) {
      return Future.error(const AnalyzerException('The analyzer is closed.'));
    }
    final request = make(_nextId++);
    final completer = Completer<Object?>();
    _pending[request.id] = completer;
    final worker = _worker;
    if (worker == null) {
      _queue.add(request);
      start();
    } else {
      worker.send(request);
    }
    return completer.future;
  }

  /// Kills the worker. Completes once it is gone. Requests without an answer
  /// fail.
  @override
  Future<void> dispose() {
    if (_disposed) return _exited.future;
    _disposed = true;
    _worker = null;
    _failAll('The analyzer was closed.');
    if (_replies == null) {
      // Never started.
      _exited.complete();
    } else {
      // The exit message closes the port. If the spawn is still on its way,
      // the isolate is killed as soon as it is there.
      _isolate?.kill(priority: Isolate.immediate);
    }
    return _exited.future;
  }

  void _onMessage(Object? message) {
    switch (message) {
      case _Ready():
        if (_disposed) return;
        _worker = message.port;
        for (final request in _queue) {
          message.port.send(request);
        }
        _queue.clear();
        _ready.complete(Duration(microseconds: message.warmUpMicroseconds));
      case _Success():
        _pending.remove(message.id)?.complete(message.value);
      case _Failure():
        _pending
            .remove(message.id)
            ?.completeError(
              AnalyzerException(message.error),
              StackTrace.fromString(message.stackTrace),
            );
      case null:
        // The worker is gone.
        if (_disposed) {
          _finishDispose();
        } else {
          _workerLost('The analyzer stopped.');
        }
    }
  }

  void _finishDispose() {
    _replies?.close();
    _replies = null;
    _isolate = null;
    if (!_exited.isCompleted) _exited.complete();
  }

  /// The worker died on its own. What it owed fails, and the next request
  /// starts a new one, which is given the model again when it needs it.
  void _workerLost(String reason) {
    _replies?.close();
    _replies = null;
    _isolate = null;
    _worker = null;
    _modelSent = false;
    _failAll(reason);
    _ready = Completer<Duration>();
  }

  void _failAll(String reason) {
    final error = AnalyzerException(reason);
    final waiting = [..._pending.values];
    _pending.clear();
    _queue.clear();
    for (final completer in waiting) {
      // Nobody may be listening any more; that is no error of its own.
      completer.future.ignore();
      completer.completeError(error);
    }
    if (!_ready.isCompleted) {
      _ready.future.ignore();
      _ready.completeError(error);
    }
  }
}

/// What the worker starts with.
class _Setup {
  const _Setup(
    this.replies,
    this.analyze,
    this.suggest,
    this.repair,
    this.warmUpSadr,
    this.warmUpAjuz,
  );

  final SendPort replies;
  final AnalysisFunction analyze;
  final SuggestionFunction suggest;
  final RepairFunction repair;
  final String warmUpSadr;
  final String warmUpAjuz;
}

/// To the worker: a request, by its id.
sealed class _Message {
  const _Message(this.id);

  final int id;
}

/// To the worker: analyze this verse, or this half on its own.
class _Request extends _Message {
  const _Request(super.id, this.sadr, this.ajuz, this.meter, this.half);

  final String sadr;
  final String ajuz;
  final String? meter;
  final bool half;
}

/// To the worker: suggest a diacritization of this verse, with the model
/// when it is the first such request.
class _SuggestRequest extends _Message {
  const _SuggestRequest(super.id, this.sadr, this.ajuz, this.model, this.half);

  final String sadr;
  final String ajuz;
  final TransferableTypedData? model;
  final bool half;
}

/// To the worker: look for a repair of the marks of this verse, with the
/// model when it has not been given yet.
class _RepairRequest extends _Message {
  const _RepairRequest(super.id, this.sadr, this.ajuz, this.model, this.half);

  final String sadr;
  final String ajuz;
  final TransferableTypedData? model;
  final bool half;
}

/// From the worker: warm, and listening on [port].
class _Ready {
  const _Ready(this.port, this.warmUpMicroseconds);

  final SendPort port;
  final int warmUpMicroseconds;
}

/// From the worker: the answer to request [id].
class _Success {
  const _Success(this.id, this.value);

  final int id;
  final Object? value;
}

/// From the worker: request [id] threw.
class _Failure {
  const _Failure(this.id, this.error, this.stackTrace);

  final int id;
  final String error;
  final String stackTrace;
}

/// The worker: warms up, says so, then answers requests one at a time.
void _workerMain(_Setup setup) {
  final requests = ReceivePort('analyzer requests');
  final watch = Stopwatch()..start();
  try {
    setup.analyze(setup.warmUpSadr, setup.warmUpAjuz, null, false);
  } catch (_) {
    // A warm-up that throws is no reason not to serve.
  }
  watch.stop();
  setup.replies.send(_Ready(requests.sendPort, watch.elapsedMicroseconds));
  requests.listen((message) {
    if (message is! _Message) return;
    try {
      final Object value = switch (message) {
        _Request() => setup.analyze(
          message.sadr,
          message.ajuz,
          message.meter,
          message.half,
        ),
        _SuggestRequest() => setup.suggest(
          message.sadr,
          message.ajuz,
          message.model?.materialize().asUint8List(),
          message.half,
        ),
        _RepairRequest() => setup.repair(
          message.sadr,
          message.ajuz,
          message.model?.materialize().asUint8List(),
          message.half,
        ),
      };
      setup.replies.send(_Success(message.id, value));
    } catch (error, stackTrace) {
      // Whatever went wrong belongs to this request alone.
      setup.replies.send(
        _Failure(message.id, error.toString(), stackTrace.toString()),
      );
    }
  });
}
