import 'dart:math';

import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The two halves of a verse, as text.
class VerseText {
  const VerseText(this.sadr, this.ajuz);

  final String sadr;
  final String ajuz;

  @override
  bool operator ==(Object other) =>
      other is VerseText && other.sadr == sadr && other.ajuz == ajuz;

  @override
  int get hashCode => Object.hash(sadr, ajuz);
}

/// Verses of known meter to try the app on: the ones the engine is tested
/// with.
final sampleVersesProvider = Provider<List<VerseText>>(
  (ref) => [
    for (final verse in engine.sampleVerses) VerseText(verse.sadr, verse.ajuz),
  ],
);

/// Where the choice of a sample comes from. Tests replace it.
final randomProvider = Provider<Random>((ref) => Random());
