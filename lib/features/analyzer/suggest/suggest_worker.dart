/// What the analyzer's worker runs to suggest a diacritization.
library;

import 'dart:typed_data';

import 'repair.dart';
import 'shakkala.dart';
import 'shakkala_model.dart';
import 'suggestion.dart';

/// The model of this isolate, opened the first time it is needed.
ShakkalaModel? _model;

/// Suggests a diacritization of [sadr] / [ajuz] with the Shakkala model.
///
/// The model is opened from [modelBytes] the first time and kept for the
/// life of the isolate; the bytes are needed only then.
///
/// With [half], [sadr] is one half on its own and [ajuz] is empty.
SuggestionView suggestWithModel(
  String sadr,
  String ajuz,
  Uint8List? modelBytes, [
  bool half = false,
]) {
  final line = suggestionLine(sadr, ajuz);
  if (line.length > Shakkala.maxLength) {
    return const SuggestionView.unavailable();
  }
  final model = _model ??= ShakkalaModel.fromBytes(
    modelBytes ?? (throw StateError('The model was not given to the worker.')),
  );
  return suggestTashkeel(model, sadr, ajuz, half: half);
}

/// Looks for a repair of the marks of [sadr] / [ajuz] with the Shakkala
/// model, opened as for [suggestWithModel].
RepairView repairWithModel(
  String sadr,
  String ajuz,
  Uint8List? modelBytes, [
  bool half = false,
]) {
  final line = suggestionLine(sadr, ajuz);
  if (line.length > Shakkala.maxLength) return const RepairView.none();
  final model = _model ??= ShakkalaModel.fromBytes(
    modelBytes ?? (throw StateError('The model was not given to the worker.')),
  );
  return repairMarks(model, sadr, ajuz, half: half);
}
