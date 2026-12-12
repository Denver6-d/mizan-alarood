"""Writes test/fixtures/shakkala_reference.json (see README.md).

    python -I -B tool/shakkala/export_reference.py MODEL_DIR
"""
import json
import sys

import numpy as np
import onnxruntime as ort

FIXTURE = 'packages/arood_engine/test/fixtures/guided_set_a.json'
TARGET = 'test/fixtures/shakkala_reference.json'
VERSES = [0, 13, 22, 40, 56]  # certain, likely, a single line, likely, none
LENGTH = 315


def main():
    model_dir = sys.argv[1]
    vocab = json.load(open(f'{model_dir}/input_vocab_to_int.json', encoding='utf-8'))
    session = ort.InferenceSession(f'{model_dir}/shakkala_v3.onnx',
                                   providers=['CPUExecutionProvider'])
    verses = json.load(open(FIXTURE, encoding='utf-8'))['verses']
    out = []
    for n in VERSES:
        v = verses[n]
        line = v['sadr'] + (' ' + v['ajuz'] if v['ajuz'] else '')
        ids = [vocab.get(c, vocab['<UNK>']) for c in line]
        x = np.zeros((1, LENGTH), dtype=np.float32)
        x[0, :len(ids)] = ids
        y = session.run(None, {'input': x})[0][0, :len(line)]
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
