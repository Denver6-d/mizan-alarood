import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../suggest/repair.dart';
import '../suggest/shakkala.dart';
import '../suggest/suggestion.dart';
import '../verse_text.dart';
import 'analyzer_service.dart';
import 'result_models.dart';

/// Where the bytes of the diacritization model come from: the bundled asset,
/// read the first time a suggestion is asked for, never before.
final modelLoaderProvider = Provider<ModelLoader>(
  (ref) => () async {
    final data = await rootBundle.load(Shakkala.asset);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  },
);

/// The analyzer of the app: one worker isolate for as long as the app runs.
///
/// The app starts it after its first frame, so that spawning and warming it
/// never delay what the user sees first. Tests put an analyzer that works in
/// place here.
final analyzerServiceProvider = Provider<Analyzer>((ref) {
  final service = AnalyzerService(loadModel: ref.watch(modelLoaderProvider));
  ref.onDispose(service.dispose);
  return service;
});

/// The result for one verse.
final analysisProvider = FutureProvider.autoDispose
    .family<AnalysisView, VerseText>(
      (ref, verse) => ref
          .watch(analyzerServiceProvider)
          .analyze(
            verse.sadr,
            verse.ajuz,
            meter: verse.meter,
            half: verse.isHalf,
          ),
    );

/// A diacritization suggested for a verse typed without (all) its marks.
final suggestionProvider = FutureProvider.autoDispose
    .family<SuggestionView, VerseText>(
      (ref, verse) => ref
          .watch(analyzerServiceProvider)
          .suggest(verse.sadr, verse.ajuz, half: verse.isHalf),
    );

/// A repair of the marks of a verse that is marked in full and does not
/// scan.
final repairProvider = FutureProvider.autoDispose.family<RepairView, VerseText>(
  (ref, verse) => ref
      .watch(analyzerServiceProvider)
      .repair(verse.sadr, verse.ajuz, half: verse.isHalf),
);
