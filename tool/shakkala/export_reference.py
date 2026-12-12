"""Writes test/fixtures/shakkala_reference.json (see README.md).

    python -I -B tool/shakkala/export_reference.py second_model6.h5 VOCAB_DIR

The reference is the original float32 Keras model (loaded with tf_keras, as
in convert_tflite.py), run on lines padded to 315; VOCAB_DIR holds
input_vocab_to_int.json.
"""
import json
import os
import sys

os.environ['TF_USE_LEGACY_KERAS'] = '1'

import numpy as np
import tf_keras as keras

FIXTURE = 'packages/arood_engine/test/fixtures/guided_set_a.json'
TARGET = 'test/fixtures/shakkala_reference.json'
VERSES = [0, 13, 22, 40, 56]  # certain, likely, a single line, likely, none
LENGTH = 315


def main():
    h5, vocab_dir = sys.argv[1:3]
    vocab = json.load(open(f'{vocab_dir}/input_vocab_to_int.json', encoding='utf-8'))
    model = keras.models.load_model(h5, compile=False)
    verses = json.load(open(FIXTURE, encoding='utf-8'))['verses']
    out = []
    for n in VERSES:
        v = verses[n]
        line = v['sadr'] + (' ' + v['ajuz'] if v['ajuz'] else '')
        ids = [vocab.get(c, vocab['<UNK>']) for c in line]
        x = np.zeros((1, LENGTH), dtype=np.float32)
        x[0, :len(ids)] = ids
        y = model.predict(x, verbose=0)[0, :len(line)]
        out.append({'fixtureIndex': n, 'line': line, 'ids': ids,
                    'raw': [[round(float(p), 7) for p in row] for row in y]})
    with open(TARGET, 'w', encoding='utf-8', newline='\n') as f:
        f.write('[\n')
        f.write(',\n'.join(json.dumps(v, ensure_ascii=False, separators=(',', ':'))
                           for v in out))
        f.write('\n]\n')
    print(f'{len(out)} verses written to {TARGET}')


if __name__ == '__main__':
    main()
