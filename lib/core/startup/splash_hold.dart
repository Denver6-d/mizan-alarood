import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// How long the splash stays on a cold start: long enough to be seen, and
/// for the analyzer to be ready when the first screen shows, never longer
/// than [maximum].
abstract final class SplashHold {
  /// The least time from the start of the process to the first frame.
  static const Duration minimum = Duration(milliseconds: 800);

  /// The most: the first frame comes by then whatever is not ready.
  static const Duration maximum = Duration(seconds: 2);

  static const MethodChannel _channel = MethodChannel('mizan/startup');

  /// The time since the process started, as Android counts it; zero where
  /// it cannot be read (another platform, or a failure), so that the hold
  /// then counts from now.
  static Future<Duration> processAge() async {
    try {
      final ms = await _channel.invokeMethod<int>('processAge');
      if (ms != null && ms >= 0) return Duration(milliseconds: ms);
    } on Object {
      // No age to go by: count from now.
    }
    return Duration.zero;
  }

  /// Holds the first frame of [binding] until [done] completes or the time
  /// since the process started (its [age] now) reaches [maximum], whichever
  /// comes first. The returned function lets it go at once; it, and both
  /// ways of letting go, let it go once only.
  static void Function() holdFirstFrame(
    WidgetsBinding binding, {
    required Duration age,
    Duration maximum = SplashHold.maximum,
  }) {
    binding.deferFirstFrame();
    var held = true;
    late final Timer cap;
    void allow() {
      if (!held) return;
      held = false;
      cap.cancel();
      binding.allowFirstFrame();
    }

    cap = Timer(_left(maximum, age, Duration.zero), allow);
    return allow;
  }

  /// Completes when the time since the process started has reached
  /// [minimum] and [ready] has completed, with a value or an error, or when
  /// it has reached [maximum]. [age] is the time since the process started,
  /// now. It never completes with an error.
  static Future<void> wait({
    required Duration age,
    required Future<void> ready,
    Duration minimum = SplashHold.minimum,
    Duration maximum = SplashHold.maximum,
  }) {
    final clock = Stopwatch()..start();
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    final cap = Timer(_left(maximum, age, clock.elapsed), finish);
    Future.wait<void>([
      Future<void>.delayed(_left(minimum, age, clock.elapsed)),
      // A worker that fails to start holds nothing: the app shows, and
      // starts the worker again with its first request.
      ready.then<void>((_) {}, onError: (Object _) {}),
    ]).then((_) => finish());
    return done.future.whenComplete(cap.cancel);
  }

  /// What is left of [limit], [age] and [since] gone.
  static Duration _left(Duration limit, Duration age, Duration since) {
    final left = limit - age - since;
    return left.isNegative ? Duration.zero : left;
  }
}
