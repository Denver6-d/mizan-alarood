import 'dart:math';

import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../verse_text.dart';

/// Verses of known meter to try the app on: the ones the engine is tested
/// with.
final sampleVersesProvider = Provider<List<VerseText>>(
  (ref) => [
    for (final verse in engine.sampleVerses) VerseText(verse.sadr, verse.ajuz),
  ],
);

/// Where the choice of a sample comes from. Tests replace it.
final randomProvider = Provider<Random>((ref) => Random());
