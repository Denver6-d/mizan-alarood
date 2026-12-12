/// Turning a line into the input of the Shakkala model, and its output into
/// the fifteen classes the engine's guided search takes. Pure Dart.
library;

import 'package:arood_engine/arood_engine.dart';

import 'shakkala_vocabulary.dart';

/// What gives, for each character of a line, the probability of each of the
/// fifteen [TashkeelClass]es, in the order of [TashkeelClass.values].
///
/// The Shakkala model is one; tests give their own.
abstract interface class Diacritizer {
  /// One row of fifteen probabilities per UTF-16 code unit of [line], which
  /// is at most [Shakkala.maxLength] long.
  List<List<double>> classProbabilities(String line);
}

/// The fixed shape of the Shakkala v3 model.
abstract final class Shakkala {
  /// The longest line the model takes: its input has this many positions.
  static const int maxLength = 315;

  /// How many classes the model gives each position.
  static const int outputClasses = 28;

  /// The asset the model is bundled as.
  static const String asset = 'assets/models/shakkala_v3_f16.tflite';

  /// The input ids of [line], one per UTF-16 code unit; a character the
  /// model does not know is [shakkalaUnknown]. Padding is left to the
  /// caller.
  static List<int> encode(String line) => [
    for (final unit in line.codeUnits)
      shakkalaVocabulary[unit] ?? shakkalaUnknown,
  ];

  /// One row of [outputClasses] probabilities folded onto the fifteen
  /// [TashkeelClass]es, each the sum of the outputs folded onto it.
  static List<double> fold(List<double> raw) {
    if (raw.length != outputClasses) {
      throw ArgumentError.value(raw.length, 'raw', 'expected $outputClasses');
    }
    final folded = List<double>.filled(TashkeelClass.values.length, 0);
    for (var k = 0; k < outputClasses; k++) {
      final cls = shakkalaFolding[k].index;
      folded[cls] = folded[cls] + raw[k];
    }
    return folded;
  }
}
