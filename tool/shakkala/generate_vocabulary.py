"""Writes lib/features/analyzer/suggest/shakkala_vocabulary.dart (README.md).

    python -I tool/shakkala/generate_vocabulary.py MODEL_DIR
"""
import io
import json
import sys
import unicodedata

TARGET = 'lib/features/analyzer/suggest/shakkala_vocabulary.dart'
SHADDA, SUKUN = '\u0651', '\u0652'
NAMES = {'': 'none', '\u064E': 'fatha', '\u064F': 'damma', '\u0650': 'kasra',
         SUKUN: 'sukun', '\u064B': 'fathatan', '\u064C': 'dammatan',
         '\u064D': 'kasratan'}


def fold(output):
    """The TashkeelClass an output class folds onto."""
    if output.startswith('<') or output == '\u0640':
        return 'none'
    marks = [m for m in output if '\u064B' <= m <= '\u0652']
    shadda = SHADDA in marks
    vowels = [m for m in marks if m != SHADDA]
    vowel = vowels[0] if vowels else ''
    if shadda and vowel == SUKUN:
        vowel = ''
    base = NAMES[vowel]
    if not shadda:
        return base
    return 'shadda' if base == 'none' else 'shadda' + base[0].upper() + base[1:]


def main():
    model_dir = sys.argv[1]
    vocab = json.load(open(f'{model_dir}/input_vocab_to_int.json', encoding='utf-8'))
    outputs = json.load(open(f'{model_dir}/output_int_to_vocab.json', encoding='utf-8'))
    specials = {k: v for k, v in vocab.items() if len(k) > 1}
    chars = sorted(((ord(k), v) for k, v in vocab.items() if len(k) == 1),
                   key=lambda x: x[1])
    assert all(c < 0x10000 for c, _ in chars)
    lines = []
    for cp, idx in chars:
        try:
            name = unicodedata.name(chr(cp)).lower()
        except ValueError:
            name = 'control'
        lines.append(f'  0x{cp:04X}: {idx}, // {name}')
    folded = []
    for k in range(len(outputs)):
        v = outputs[str(k)]
        desc = v if v.startswith('<') else ' + '.join(
            unicodedata.name(c).split()[-1].lower() for c in v)
        folded.append(f'  TashkeelClass.{fold(v)}, // {k}: {desc}')
    unused = sorted(set(range(max(vocab.values()) + 1)) - set(vocab.values()))
    src = f'''/// The vocabulary of the Shakkala v3 model and the folding of its outputs.
///
/// Generated from the model's input_vocab_to_int.json and
/// output_int_to_vocab.json (Shakkala v3, MIT, (c) 2017 Shakkala Project)
/// by tool/shakkala/generate_vocabulary.py. Do not edit by hand.
library;

import 'package:arood_engine/arood_engine.dart';

/// The id of a padding position.
const int shakkalaPad = {specials['<PAD>']};

/// The id of a character the model does not know.
const int shakkalaUnknown = {specials['<UNK>']};

/// The ids of the model's start and end tokens. The model is run without
/// them; they are kept for completeness.
const int shakkalaGo = {specials['<GO>']};
const int shakkalaEos = {specials['<EOS>']};

/// The id of each character the model knows, by its UTF-16 code unit.
///
/// With the four tokens above the vocabulary has {len(vocab)} entries; their
/// ids run from 0 to {max(vocab.values())}, and id {', '.join(map(str, unused))} is not used.
const Map<int, int> shakkalaVocabulary = {{
{chr(10).join(lines)}
}};

/// The {len(outputs)} output classes of the model, folded onto the 15
/// [TashkeelClass]es: the tokens and the tatweel are no mark, and a shadda
/// goes with its vowel whichever order the model writes them in.
const List<TashkeelClass> shakkalaFolding = [
{chr(10).join(folded)}
];
'''
    io.open(TARGET, 'w', encoding='utf-8', newline='\n').write(src)
    print(f'{len(vocab)} entries, {len(outputs)} classes written to {TARGET}')


if __name__ == '__main__':
    main()
