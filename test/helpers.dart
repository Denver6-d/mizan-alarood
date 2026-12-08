import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/app.dart';

/// Starts the whole app, with [overrides] on top of its providers.
Future<void> pumpApp(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(overrides: overrides, child: const MizanAlaroodApp()),
  );
  await tester.pumpAndSettle();
}
