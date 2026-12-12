# Shakkala tools

The app runs Shakkala v3 (MIT, (c) 2017 Shakkala Project) as a TensorFlow
Lite model. These scripts make the files derived from it. They need Python 3;
`convert_tflite.py` also needs `tensorflow`, `tf_keras` and `h5py`, and
`export_reference.py` needs `numpy` and `onnxruntime` (keep them in a venv).

- `convert_tflite.py H5 OUT` converts the original Keras model
  (`second_model6.h5` from the Shakkala repository, Keras 2.1.6) to TFLite
  with builtin ops only (no Flex) and float16 weights, input `[1, 315]`
  float32. The LSTMs use `hard_sigmoid` as Keras 2 defines it, so the model
  is loaded with `tf_keras`, not Keras 3. The result is
  `assets/models/shakkala_v3_f16.tflite`.
- `generate_vocabulary.py MODEL_DIR` writes
  `lib/features/analyzer/suggest/shakkala_vocabulary.dart` from the model's
  `input_vocab_to_int.json` and `output_int_to_vocab.json`.
- `export_reference.py MODEL_DIR` runs the float32 model (its ONNX export,
  identical to the Keras model within 5e-7) on five verses of the engine
  fixture and writes `test/fixtures/shakkala_reference.json`: for each, the
  line given to the model, its input ids and the model's 28 raw class
  probabilities per character. The app's encoding and folding are tested
  against it, and the float16 model within 2e-3 of it.
- `generate_set_a.py` writes `integration_test/set_a.dart`.

`MODEL_DIR` holds `shakkala_v3.onnx` and the two vocabulary files.

The float16 model was chosen over float32 (10.8 MB) and dynamic-range int8
(3.4 MB) because its decisions through the guided search (meter, confidence,
top two) are those of the float32 model on all 69 verses of set A and all 261
clean verses of the Ashaar evaluation set, at half the size; int8 changed one
decision of set A and lost one correct meter. Running on the real length
instead of padding to 315 changed 5 of the 69 decisions, so the input stays
padded.
