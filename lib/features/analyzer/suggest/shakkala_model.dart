/// The Shakkala model, run with ONNX Runtime through FFI (package fonnx).
///
/// Nothing here depends on Flutter: it runs in any isolate, the analyzer's
/// worker included. The model is opened from its bytes, so it never has to
/// be written to a file.
library;

import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:fonnx/onnx/ort.dart';
import 'package:fonnx/onnx/ort_ffi_bindings.dart' hide calloc, free, malloc;

import 'shakkala.dart';

/// An open session of the model. Expensive to open, cheap to run; one is
/// kept for as long as the isolate that opened it lives.
class ShakkalaModel implements Diacritizer {
  ShakkalaModel._(this._api, this._env, this._session, this._memoryInfo);

  /// Opens the model from the bytes of `shakkala_v3.onnx`.
  factory ShakkalaModel.fromBytes(Uint8List bytes) {
    final base = OrtGetApiBase().ref;
    final apiPointer = base.GetApi.asFunction<Pointer<OrtApi> Function(int)>()(
      ORT_API_VERSION,
    );
    if (apiPointer == nullptr) {
      throw StateError('ONNX Runtime does not offer API $ORT_API_VERSION');
    }
    final api = apiPointer.ref;
    final env = calloc<Pointer<OrtEnv>>();
    final options = calloc<Pointer<OrtSessionOptions>>();
    final session = calloc<Pointer<OrtSession>>();
    final memoryInfo = calloc<Pointer<OrtMemoryInfo>>();
    final data = calloc<Uint8>(bytes.length);
    try {
      _check(api, api.createEnv(env));
      api.createSessionOptions(options);
      data.asTypedList(bytes.length).setAll(0, bytes);
      final create =
          api.CreateSessionFromArray.asFunction<
            Pointer<OrtStatus> Function(
              Pointer<OrtEnv>,
              Pointer<Void>,
              int,
              Pointer<OrtSessionOptions>,
              Pointer<Pointer<OrtSession>>,
            )
          >();
      _check(
        api,
        create(env.value, data.cast(), bytes.length, options.value, session),
      );
      api.createCpuMemoryInfo(memoryInfo);
      return ShakkalaModel._(api, env, session, memoryInfo);
    } catch (_) {
      if (session.value != nullptr) api.releaseSession(session.value);
      if (env.value != nullptr) api.releaseEnv(env.value);
      calloc
        ..free(env)
        ..free(session)
        ..free(memoryInfo);
      rethrow;
    } finally {
      if (options.value != nullptr) api.releaseSessionOptions(options.value);
      calloc
        ..free(options)
        ..free(data);
    }
  }

  final OrtApi _api;
  final Pointer<Pointer<OrtEnv>> _env;
  final Pointer<Pointer<OrtSession>> _session;
  final Pointer<Pointer<OrtMemoryInfo>> _memoryInfo;
  bool _closed = false;

  static const String _inputName = 'input';
  static const String _outputName = 'dense_7';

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
    const length = Shakkala.maxLength;
    const classes = Shakkala.outputClasses;
    final input = calloc<Float>(length);
    final shape = calloc<Int64>(2);
    final inputValue = calloc<Pointer<OrtValue>>();
    final outputValue = calloc<Pointer<OrtValue>>();
    final inputNames = calloc<Pointer<Char>>();
    final outputNames = calloc<Pointer<Char>>();
    final inputName = _inputName.toNativeUtf8();
    final outputName = _outputName.toNativeUtf8();
    final runOptions = calloc<Pointer<OrtRunOptions>>();
    final data = calloc<Pointer<Void>>();
    try {
      // Ids, padded with 0 to the fixed length, as float32.
      input.asTypedList(length)
        ..fillRange(0, length, 0)
        ..setAll(0, [for (final id in ids) id.toDouble()]);
      shape[0] = 1;
      shape[1] = length;
      _check(
        _api,
        _api.createTensorWithDataAsOrtValue(
          inputValue,
          memoryInfo: _memoryInfo.value,
          inputData: input.cast(),
          inputDataLengthInBytes: length * sizeOf<Float>(),
          inputShape: shape,
          inputShapeLengthInBytes: 2,
          onnxTensorElementDataType: ONNXTensorElementDataType
              .ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT
              .value,
        ),
      );
      inputNames[0] = inputName.cast();
      outputNames[0] = outputName.cast();
      _api.createRunOptions(runOptions);
      _api.run(
        session: _session.value,
        runOptions: runOptions.value,
        inputNames: inputNames,
        inputValues: inputValue,
        inputCount: 1,
        outputNames: outputNames,
        outputCount: 1,
        outputValues: outputValue,
      );
      _api.getTensorMutableData(outputValue.value, data);
      final out = data.value.cast<Float>().asTypedList(length * classes);
      return [
        for (var i = 0; i < line.length; i++)
          List<double>.generate(classes, (k) => out[i * classes + k]),
      ];
    } finally {
      if (outputValue.value != nullptr) _api.releaseValue(outputValue.value);
      if (inputValue.value != nullptr) _api.releaseValue(inputValue.value);
      if (runOptions.value != nullptr) {
        _api.releaseRunOptions(runOptions.value);
      }
      calloc
        ..free(input)
        ..free(shape)
        ..free(inputValue)
        ..free(outputValue)
        ..free(inputNames)
        ..free(outputNames)
        ..free(inputName)
        ..free(outputName)
        ..free(runOptions)
        ..free(data);
    }
  }

  @override
  List<List<double>> classProbabilities(String line) => [
    for (final row in run(line)) Shakkala.fold(row),
  ];

  /// Releases the session. The model cannot be run after.
  void close() {
    if (_closed) return;
    _closed = true;
    _api.releaseMemoryInfo(_memoryInfo.value);
    _api.releaseSession(_session.value);
    _api.releaseEnv(_env.value);
    calloc
      ..free(_memoryInfo)
      ..free(_session)
      ..free(_env);
  }

  static void _check(OrtApi api, Pointer<OrtStatus> status) {
    if (status.isError) {
      throw StateError(
        'ONNX Runtime: ${api.getErrorCodeMessage(status)} '
        '${api.consumeErrorMessage(status)}',
      );
    }
  }
}
