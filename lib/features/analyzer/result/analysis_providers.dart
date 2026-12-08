import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../verse_text.dart';
import 'analyzer_service.dart';
import 'result_models.dart';

/// The analyzer of the app: one worker isolate for as long as the app runs.
///
/// The app starts it after its first frame, so that spawning and warming it
/// never delay what the user sees first. Tests put an analyzer that works in
/// place here.
final analyzerServiceProvider = Provider<Analyzer>((ref) {
  final service = AnalyzerService();
  ref.onDispose(service.dispose);
  return service;
});

/// The result for one verse.
final analysisProvider = FutureProvider.autoDispose
    .family<AnalysisView, VerseText>(
      (ref, verse) =>
          ref.watch(analyzerServiceProvider).analyze(verse.sadr, verse.ajuz),
    );
