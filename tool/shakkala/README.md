# Shakkala tools

The app runs Shakkala v3 (MIT, (c) 2017 Shakkala Project) as an ONNX model.
These scripts make the files derived from it. They need Python 3; the second
also needs `numpy` and `onnxruntime`.

- `generate_vocabulary.py MODEL_DIR` writes
  `lib/features/analyzer/suggest/shakkala_vocabulary.dart` from the model's
  `input_vocab_to_int.json` and `output_int_to_vocab.json`.
- `export_reference.py MODEL_DIR` runs the model on five verses of the engine
  fixture and writes `test/fixtures/shakkala_reference.json`: for each, the
  line given to the model, its input ids and the model's 28 raw class
  probabilities per character. The app's encoding and folding are tested
  against it.

`MODEL_DIR` holds `shakkala_v3.onnx` and the two vocabulary files. The model
itself is bundled as `assets/models/shakkala_v3.onnx`.
