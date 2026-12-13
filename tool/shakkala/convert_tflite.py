"""Converts Shakkala v3 from its original Keras file to TFLite (float16).

    python -I tool/shakkala/convert_tflite.py second_model6.h5 \
        assets/models/shakkala_v3_f16.tflite

second_model6.h5 is shakkala/model/second_model6.h5 of
https://github.com/Barqawiz/Shakkala (Keras 2.1.6). It is loaded with
tf_keras (Keras 2): Keras 3 defines hard_sigmoid, the gate activation of its
LSTMs, with another slope. Only builtin TFLite ops are allowed, so the model
needs no Flex delegate; the LSTMs become WHILE loops. The input stays fixed
at [1, 315]: the model was trained on padded lines.
"""
import os
import sys

os.environ['TF_USE_LEGACY_KERAS'] = '1'

import tensorflow as tf
import tf_keras as keras

LENGTH = 315


def main(h5, out):
    source = keras.models.load_model(h5, compile=False)
    # The same network with a batch of one (the h5 has a free batch).
    inp = keras.Input(batch_shape=(1, LENGTH), name='input')
    x = inp
    for layer in source.layers:
        cfg = layer.get_config()
        cfg.pop('batch_input_shape', None)
        clone = layer.__class__.from_config(cfg)
        x = clone(x)
        clone.set_weights(layer.get_weights())
    model = keras.Model(inp, x)

    conv = tf.lite.TFLiteConverter.from_keras_model(model)
    conv.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS]
    conv.optimizations = [tf.lite.Optimize.DEFAULT]
    conv.target_spec.supported_types = [tf.float16]
    data = conv.convert()
    with open(out, 'wb') as f:
        f.write(data)
    print(out, len(data), 'bytes')


if __name__ == '__main__':
    main(*sys.argv[1:3])
