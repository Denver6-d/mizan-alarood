/// The vocabulary of the Shakkala v3 model and the folding of its outputs.
///
/// Generated from the model's input_vocab_to_int.json and
/// output_int_to_vocab.json (Shakkala v3, MIT, (c) 2017 Shakkala Project)
/// by tool/shakkala/generate_vocabulary.py. Do not edit by hand.
library;

import 'package:arood_engine/arood_engine.dart';

/// The id of a padding position.
const int shakkalaPad = 0;

/// The id of a character the model does not know.
const int shakkalaUnknown = 1;

/// The ids of the model's start and end tokens. The model is run without
/// them; they are kept for completeness.
const int shakkalaGo = 2;
const int shakkalaEos = 3;

/// The id of each character the model knows, by its UTF-16 code unit.
///
/// With the four tokens above the vocabulary has 120 entries; their
/// ids run from 0 to 120, and id 4 is not used.
const Map<int, int> shakkalaVocabulary = {
  0x00B0: 5, // degree sign
  0x0648: 6, // arabic letter waw
  0x03B5: 7, // greek small letter epsilon
  0x0009: 8, // control
  0x0640: 9, // arabic tatweel
  0x06F8: 10, // extended arabic-indic digit eight
  0x0638: 11, // arabic letter zah
  0x03C8: 12, // greek small letter psi
  0xFEDB: 13, // arabic letter kaf initial form
  0x03C7: 14, // greek small letter chi
  0x0622: 15, // arabic letter alef with madda above
  0xFE81: 16, // arabic letter alef with madda above isolated form
  0x061B: 17, // arabic semicolon
  0x0634: 18, // arabic letter sheen
  0x062E: 19, // arabic letter khah
  0x03C5: 20, // greek small letter upsilon
  0xFEF9: 21, // arabic ligature lam with alef with hamza below isolated form
  0x062A: 22, // arabic letter teh
  0x2026: 23, // horizontal ellipsis
  0x063A: 24, // arabic letter ghain
  0xFD3F: 25, // ornate right parenthesis
  0x03C1: 26, // greek small letter rho
  0x03C3: 27, // greek small letter sigma
  0x0020: 28, // space
  0x0644: 29, // arabic letter lam
  0x00BB: 30, // right-pointing double angle quotation mark
  0x200D: 31, // zero width joiner
  0xFE91: 32, // arabic letter beh initial form
  0xFED3: 33, // arabic letter feh initial form
  0x2018: 34, // left single quotation mark
  0x03BA: 35, // greek small letter kappa
  0x03B9: 36, // greek small letter iota
  0x06D2: 37, // arabic letter yeh barree
  0x0642: 38, // arabic letter qaf
  0x0649: 39, // arabic letter alef maksura
  0x00AD: 40, // soft hyphen
  0x2019: 41, // right single quotation mark
  0x2013: 42, // en dash
  0xFEE3: 43, // arabic letter meem initial form
  0xFD3E: 44, // ornate left parenthesis
  0x0670: 45, // arabic letter superscript alef
  0x0641: 46, // arabic letter feh
  0x03B1: 47, // greek small letter alpha
  0x0645: 48, // arabic letter meem
  0x0647: 49, // arabic letter heh
  0x0624: 50, // arabic letter waw with hamza above
  0x03B8: 51, // greek small letter theta
  0x200B: 52, // zero width space
  0xFB90: 53, // arabic letter keheh initial form
  0x03BC: 54, // greek small letter mu
  0x201C: 55, // left double quotation mark
  0x0626: 56, // arabic letter yeh with hamza above
  0xFE87: 57, // arabic letter alef with hamza below isolated form
  0xFE88: 58, // arabic letter alef with hamza below final form
  0x062C: 59, // arabic letter jeem
  0x200F: 60, // right-to-left mark
  0xFE84: 61, // arabic letter alef with hamza above final form
  0x2022: 62, // bullet
  0x03BD: 63, // greek small letter nu
  0x05D5: 64, // hebrew letter vav
  0x0631: 65, // arabic letter reh
  0xFEE0: 66, // arabic letter lam medial form
  0x0671: 67, // arabic letter alef wasla
  0x0627: 68, // arabic letter alef
  0x03AD: 69, // greek small letter epsilon with tonos
  0x064A: 70, // arabic letter yeh
  0x062B: 71, // arabic letter theh
  0x0643: 72, // arabic letter kaf
  0x0623: 73, // arabic letter alef with hamza above
  0x00AB: 74, // left-pointing double angle quotation mark
  0x0635: 75, // arabic letter sad
  0xFE94: 76, // arabic letter teh marbuta final form
  0x03CC: 77, // greek small letter omicron with tonos
  0x03C4: 78, // greek small letter tau
  0xFEFB: 79, // arabic ligature lam with alef isolated form
  0x03B3: 80, // greek small letter gamma
  0x0646: 81, // arabic letter noon
  0x0633: 82, // arabic letter seen
  0xFEF5: 83, // arabic ligature lam with alef with madda above isolated form
  0x00A0: 84, // no-break space
  0x201D: 85, // right double quotation mark
  0x062D: 86, // arabic letter hah
  0xFE83: 87, // arabic letter alef with hamza above isolated form
  0xFEF4: 88, // arabic letter yeh medial form
  0x03C9: 89, // greek small letter omega
  0xFE8C: 90, // arabic letter yeh with hamza above medial form
  0x066A: 91, // arabic percent sign
  0x0632: 92, // arabic letter zain
  0x0637: 93, // arabic letter tah
  0x202B: 94, // right-to-left embedding
  0x0639: 95, // arabic letter ain
  0xFE82: 96, // arabic letter alef with madda above final form
  0x0630: 97, // arabic letter thal
  0xFEF7: 98, // arabic ligature lam with alef with hamza above isolated form
  0xFEDF: 99, // arabic letter lam initial form
  0xFE8B: 100, // arabic letter yeh with hamza above initial form
  0x061F: 101, // arabic question mark
  0xFEE7: 102, // arabic letter noon initial form
  0x03CE: 103, // greek small letter omega with tonos
  0x062F: 104, // arabic letter dal
  0x06CC: 105, // arabic letter farsi yeh
  0x06F7: 106, // extended arabic-indic digit seven
  0x0629: 107, // arabic letter teh marbuta
  0x202C: 108, // pop directional formatting
  0x06F5: 109, // extended arabic-indic digit five
  0x00B4: 110, // acute accent
  0x0636: 111, // arabic letter dad
  0x03AF: 112, // greek small letter iota with tonos
  0xFE92: 113, // arabic letter beh medial form
  0x03BF: 114, // greek small letter omicron
  0x2030: 115, // per mille sign
  0x03C0: 116, // greek small letter pi
  0x200E: 117, // left-to-right mark
  0x0628: 118, // arabic letter beh
  0x0625: 119, // arabic letter alef with hamza below
  0x0621: 120, // arabic letter hamza
};

/// The 28 output classes of the model, folded onto the 15
/// [TashkeelClass]es: the tokens and the tatweel are no mark, and a shadda
/// goes with its vowel whichever order the model writes them in.
const List<TashkeelClass> shakkalaFolding = [
  TashkeelClass.none, // 0: <PAD>
  TashkeelClass.none, // 1: <UNK>
  TashkeelClass.none, // 2: <GO>
  TashkeelClass.none, // 3: <EOS>
  TashkeelClass.none, // 4: tatweel
  TashkeelClass.fatha, // 5: fatha
  TashkeelClass.shaddaDamma, // 6: damma + shadda
  TashkeelClass.shaddaFatha, // 7: fatha + shadda
  TashkeelClass.none, // 8: tatweel
  TashkeelClass.shaddaKasra, // 9: shadda + kasra
  TashkeelClass.shadda, // 10: shadda
  TashkeelClass.shadda, // 11: sukun + shadda
  TashkeelClass.shaddaKasratan, // 12: shadda + kasratan
  TashkeelClass.shaddaKasra, // 13: kasra + shadda
  TashkeelClass.shaddaKasratan, // 14: kasratan + shadda
  TashkeelClass.shaddaDammatan, // 15: dammatan + shadda
  TashkeelClass.shaddaFatha, // 16: shadda + fatha
  TashkeelClass.damma, // 17: damma
  TashkeelClass.shaddaDammatan, // 18: shadda + dammatan
  TashkeelClass.shaddaFathatan, // 19: shadda + fathatan
  TashkeelClass.sukun, // 20: sukun
  TashkeelClass.kasratan, // 21: kasratan
  TashkeelClass.kasra, // 22: kasra
  TashkeelClass.shaddaDamma, // 23: shadda + damma
  TashkeelClass.shaddaFathatan, // 24: fathatan + shadda
  TashkeelClass.dammatan, // 25: dammatan
  TashkeelClass.fathatan, // 26: fathatan
  TashkeelClass.shadda, // 27: shadda + shadda
];
