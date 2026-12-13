/// The Shakkala model, run with LiteRT (TensorFlow Lite) through FFI
/// (package flutter_litert).
///
/// The model is Shakkala v3 converted from its original Keras file to
/// TFLite with builtin ops only and float16 weights
/// (tool/shakkala/convert_tflite.py). Nothing here depends on Flutter: it
/// runs in any isolate, the analyzer's worker included. The model is opened
/// from its bytes, so it never has to be written to a file.
library;

import 'dart:typed_data';

import 'package:flutter_litert/flutter_litert.dart';

import 'shakkala.dart';

/// An open interpreter of the model. Expensive to open, cheap to run; one is
/// kept for as long as the isolate that opened it lives.
class ShakkalaModel implements Diacritizer {
  ShakkalaModel._(this._interpreter, this._options);

  /// Opens the model from the bytes of `shakkala_v3_f16.tflite`.
  factory ShakkalaModel.fromBytes(Uint8List bytes) {
    final options = InterpreterOptions()..threads = threads;
    try {
      final interpreter = Interpreter.fromBuffer(bytes, options: options)
        ..allocateTensors();
      final input = interpreter.getInputTensor(0).shape;
      final output = interpreter.getOutputTensor(0).shape;
      if (input.length != 2 ||
          input[1] != Shakkala.maxLength ||
          output.length != 3 ||
          output[1] != Shakkala.maxLength ||
          output[2] != Shakkala.outputClasses) {
        interpreter.close();
        throw StateError('Unexpected model shapes: $input -> $output');
      }
      return ShakkalaModel._(interpreter, options);
    } catch (_) {
      options.delete();
      rethrow;
    }
  }

  /// The CPU threads the interpreter may use.
  static const int threads = 2;

  final Interpreter _interpreter;
  final InterpreterOptions _options;
  bool _closed = false;

  /// The model's own output: [Shakkala.outputClasses] probabilities for each
  /// code unit of [line].
  List<List<double>> run(String line) {
    if (_closed) throw StateError('The model is closed.');
    final ids = Shakkala.encode(line);
    if (ids.length > Shakkala.maxLength) {
      throw ArgumentError.value(
        line.length,
        'line',
        'longer than ${Shakkala.maxLength}',
      );
    }
    const classes = Shakkala.outputClasses;
    // Ids, padded with 0 to the fixed length, as float32: the model was
    // trained on padded lines, and its backward LSTMs see the padding.
    _interpreter.getInputTensor(0).asFloat32View()
      ..fillRange(0, Shakkala.maxLength, 0)
      ..setAll(0, [for (final id in ids) id.toDouble()]);
    _interpreter.invoke();
    final out = _interpreter.getOutputTensor(0).asFloat32View();
    return [
      for (var i = 0; i < ids.length; i++)
        List<double>.generate(classes, (k) => out[i * classes + k]),
    ];
  }

  @override
  List<List<double>> classProbabilities(String line) => [
    for (final row in run(line)) Shakkala.fold(row),
  ];

  /// Releases the interpreter. The model cannot be run after.
  void close() {
    if (_closed) return;
    _closed = true;
    _interpreter.close();
    _options.delete();
  }
}
