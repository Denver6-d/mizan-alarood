import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../verse_text.dart';
import 'result_mapper.dart';
import 'result_models.dart';

/// Analyzes a verse and gives back what the result screen shows.
typedef AnalysisRunner = Future<AnalysisView> Function(
  String sadr,
  String ajuz,
);

/// Runs the analysis in a short-lived isolate.
///
/// The first analysis in an isolate builds the meter tables, which takes
/// several frames; done here it never holds up the interface. Later calls
/// pay that cost again, each in its own isolate, and still stay off the UI
/// thread.
Future<AnalysisView> analyzeInBackground(String sadr, String ajuz) =>
    Isolate.run(() => analyzeToView(sadr, ajuz));

/// How a verse gets analyzed. Tests run it in place.
final analysisRunnerProvider = Provider<AnalysisRunner>(
  (ref) => analyzeInBackground,
);

/// The result for one verse.
final analysisProvider = FutureProvider.autoDispose
    .family<AnalysisView, VerseText>(
      (ref, verse) => ref.watch(analysisRunnerProvider)(verse.sadr, verse.ajuz),
    );
