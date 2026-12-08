/// Analyzes verses in one long-lived isolate, off the UI thread.
///
/// Pure Dart: nothing here depends on Flutter.
library;

import 'dart:async';
import 'dart:isolate';

import '../verse_text.dart';
import 'result_mapper.dart';
import 'result_models.dart';

/// Analyzes a verse and gives back what the result screen shows.
///
/// It runs in the worker, so it has to be a top-level or a static function.
typedef AnalysisFunction = AnalysisView Function(String sadr, String ajuz);

/// What the app asks its analyses from.
abstract interface class Analyzer {
  /// Gets ready to serve. Calling it again does nothing.
  void start();

  /// The analysis of a verse.
  Future<AnalysisView> analyze(String sadr, String ajuz);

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
/// The worker is spawned by [start], or by the first [analyze] if that comes
/// sooner. It warms itself by analyzing one verse, which builds the tables
/// of the engine, and from then on answers each request in turn. A request
/// made before the worker is ready waits in a queue. An analysis that throws
/// fails its own request and leaves the worker serving.
class AnalyzerService implements Analyzer {
  AnalyzerService({this.analysis = analyzeToView, VerseText? warmUpVerse})
    : _warmUpVerse = warmUpVerse ?? ResultMapper.warmUpVerse;

  /// What the worker runs for each request.
  final AnalysisFunction analysis;
  final VerseText _warmUpVerse;

  /// The requests that wait for an answer, by their id.
  final Map<int, Completer<AnalysisView>> _pending = {};

  /// The requests made before the worker was ready, in order.
  final List<_Request> _queue = [];

  final Completer<void> _exited = Completer<void>();
  Completer<Duration> _ready = Completer<Duration>();

  ReceivePort? _replies;
  Isolate? _isolate;
  SendPort? _worker;
  int _nextId = 0;
  bool _disposed = false;

  /// Whether the worker is warm and serving.
  bool get isReady => _worker != null;

  /// Completes when the worker is warm, with the time the warm-up analysis
  /// took in it.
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
      _Setup(replies.sendPort, analysis, _warmUpVerse.sadr, _warmUpVerse.ajuz),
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
  Future<AnalysisView> analyze(String sadr, String ajuz) {
    if (_disposed) {
      return Future.error(const AnalyzerException('The analyzer is closed.'));
    }
    final request = _Request(_nextId++, sadr, ajuz);
    final completer = Completer<AnalysisView>();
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
        _pending.remove(message.id)?.complete(message.view);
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
  /// starts a new one.
  void _workerLost(String reason) {
    _replies?.close();
    _replies = null;
    _isolate = null;
    _worker = null;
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
  const _Setup(this.replies, this.analyze, this.warmUpSadr, this.warmUpAjuz);

  final SendPort replies;
  final AnalysisFunction analyze;
  final String warmUpSadr;
  final String warmUpAjuz;
}

/// To the worker: analyze this verse.
class _Request {
  const _Request(this.id, this.sadr, this.ajuz);

  final int id;
  final String sadr;
  final String ajuz;
}

/// From the worker: warm, and listening on [port].
class _Ready {
  const _Ready(this.port, this.warmUpMicroseconds);

  final SendPort port;
  final int warmUpMicroseconds;
}

/// From the worker: the answer to request [id].
class _Success {
  const _Success(this.id, this.view);

  final int id;
  final AnalysisView view;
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
    setup.analyze(setup.warmUpSadr, setup.warmUpAjuz);
  } catch (_) {
    // A warm-up that throws is no reason not to serve.
  }
  watch.stop();
  setup.replies.send(_Ready(requests.sendPort, watch.elapsedMicroseconds));
  requests.listen((message) {
    if (message is! _Request) return;
    try {
      final view = setup.analyze(message.sadr, message.ajuz);
      setup.replies.send(_Success(message.id, view));
    } catch (error, stackTrace) {
      // Whatever went wrong belongs to this request alone.
      setup.replies.send(
        _Failure(message.id, error.toString(), stackTrace.toString()),
      );
    }
  });
}
