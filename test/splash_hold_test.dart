// The hold of the splash on a cold start (lib/core/startup/splash_hold.dart):
// at least the minimum from the start of the process and until the
// analyzer is ready, never past the maximum, and never stuck.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/core/startup/splash_hold.dart';

void main() {
  // Short limits, so that the test runs on real time.
  const minimum = Duration(milliseconds: 80);
  const maximum = Duration(milliseconds: 200);

  Future<int> waitedMs(
    Future<void> ready, {
    Duration age = Duration.zero,
  }) async {
    final clock = Stopwatch()..start();
    await SplashHold.wait(
      age: age,
      ready: ready,
      minimum: minimum,
      maximum: maximum,
    );
    return clock.elapsedMilliseconds;
  }

  test('the limits of the app', () {
    expect(SplashHold.minimum, const Duration(milliseconds: 800));
    expect(SplashHold.maximum, const Duration(seconds: 2));
  });

  test('a worker ready at once: held for the minimum', () async {
    final ms = await waitedMs(Future.value());
    expect(ms, greaterThanOrEqualTo(70));
    expect(ms, lessThan(180));
  });

  test('the minimum counts from the start of the process', () async {
    final ms = await waitedMs(
      Future.value(),
      age: const Duration(milliseconds: 60),
    );
    expect(ms, lessThan(60));
    // Past it already: no wait at all.
    expect(
      await waitedMs(Future.value(), age: const Duration(seconds: 1)),
      lessThan(40),
    );
  });

  test('a worker slower than the minimum: held until it is ready', () async {
    final ms = await waitedMs(
      Future<void>.delayed(const Duration(milliseconds: 140)),
    );
    expect(ms, greaterThanOrEqualTo(130));
    expect(ms, lessThan(195));
  });

  test('a worker that never gets ready: let go at the maximum', () async {
    final ms = await waitedMs(Completer<void>().future);
    expect(ms, greaterThanOrEqualTo(190));
    expect(ms, lessThan(300));
  });

  test('a worker that fails to start: let go at the minimum', () async {
    final ms = await waitedMs(Future<void>.error(StateError('no isolate')));
    expect(ms, greaterThanOrEqualTo(70));
    expect(ms, lessThan(180));
  });

  test('no age to go by: zero, so that the hold counts from now', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // No handler for the channel, as on a platform without one.
    expect(await SplashHold.processAge(), Duration.zero);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('mizan/startup'), (
          call,
        ) async {
          expect(call.method, 'processAge');
          return 350;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('mizan/startup'), null),
    );
    expect(await SplashHold.processAge(), const Duration(milliseconds: 350));
  });

  testWidgets('the first frame is held, and let go once, at the latest at '
      'the maximum', (tester) async {
    final binding = tester.binding;
    expect(binding.sendFramesToEngine, isTrue);
    final allow = SplashHold.holdFirstFrame(
      binding,
      age: Duration.zero,
      maximum: const Duration(milliseconds: 200),
    );
    expect(binding.sendFramesToEngine, isFalse);
    await tester.pump(const Duration(milliseconds: 199));
    expect(binding.sendFramesToEngine, isFalse);
    await tester.pump(const Duration(milliseconds: 2));
    expect(binding.sendFramesToEngine, isTrue);
    // Letting go again does nothing (a second allowFirstFrame would fail).
    allow();
    allow();
    expect(binding.sendFramesToEngine, isTrue);
  });

  testWidgets('let go before the maximum: the cap does nothing after', (
    tester,
  ) async {
    final binding = tester.binding;
    final allow = SplashHold.holdFirstFrame(
      binding,
      age: Duration.zero,
      maximum: const Duration(milliseconds: 200),
    );
    expect(binding.sendFramesToEngine, isFalse);
    allow();
    expect(binding.sendFramesToEngine, isTrue);
    await tester.pump(const Duration(milliseconds: 300));
    expect(binding.sendFramesToEngine, isTrue);
  });
}
