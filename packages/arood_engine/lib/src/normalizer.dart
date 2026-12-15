import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'chars.dart';

/// The sukun shape used in Quranic script (small high dotless head of khah).
const String _quranicSukun = '\u06E1';

/// Open tanween shapes used in Quranic script.
const Map<String, String> _quranicTanween = {
  '\u08F0': fathatan,
  '\u08F1': dammatan,
  '\u08F2': kasratan,
};

/// Quranic annotation signs: honorifics, pause marks, small high letters,
/// verse and section signs.
final RegExp _quranicMarks = RegExp(
  '[\u0610-\u061A\u06D6-\u06ED\u08D3-\u08FF]',
);

/// Invisible formatting characters.
final RegExp _invisible = RegExp(
  '[\u061C\u200B-\u200F\u202A-\u202E\u2066-\u2069\uFEFF]',
);

/// The Arabic presentation forms: the shapes of the letters by their place
/// in a word, and the ligatures. Text taken from a PDF is often written in
/// them. U+FEFF, at the end of the second block, is not one of them.
final RegExp _presentationForm = RegExp('[\uFB50-\uFDFF\uFE70-\uFEFE]');

/// A mark given a space to stand on: what the standard decomposes a mark
/// on its own to.
final RegExp _markOnSpace = RegExp('^ [\u064B-\u0652\u0670]+\$');

const String _farsiYeh = '\u06CC';
const String _keheh = '\u06A9';

/// [input] with the letters that other keyboards and PDFs write in other
/// code points brought to the letters of the Arabic block:
///
/// * Persian \u06CC and \u06A9 become \u064A and \u0643.
/// * An Arabic presentation form (U+FB50 to U+FDFF, U+FE70 to U+FEFF)
///   becomes what it stands for by its compatibility decomposition: \uFEFB is \u0644\u0627
///   and \uFDF2 is \u0627\u0644\u0644\u0647. A mark on its own (\uFE76) joins the letter before it,
///   without the space the decomposition stands it on.
///
/// Nothing else is touched: this is not NFKC of the whole text.
String foldLetterForms(String input) {
  final text = input.replaceAllMapped(_presentationForm, (m) {
    final expanded = unorm.nfkc(m[0]!);
    return _markOnSpace.hasMatch(expanded) ? expanded.substring(1) : expanded;
  });
  return text.replaceAll(_farsiYeh, '\u064A').replaceAll(_keheh, '\u0643');
}

const String _marks = '\u064B-\u0652\u0670';
final RegExp _alifHamzaAbove = RegExp('$alif([$_marks]*)$hamzaAbove');
final RegExp _alifHamzaBelow = RegExp('$alif([$_marks]*)$hamzaBelow');

/// Rule 1: brings [input] to the form the rest of the engine works on.
///
/// * Persian ی and ک and the Arabic presentation forms become the letters
///   they stand for ([foldLetterForms]).
/// * Unicode NFC.
/// * Alif followed by a combining hamza becomes أ / إ, even when a haraka sits
///   between the two.
/// * Tatweel and Quranic annotation marks are removed.
///
/// Hamza letters (أ إ ؤ ئ ء) are consonants and are never reduced to their
/// seats. Alif wasla (ٱ) and dagger alif are kept: both carry meaning.
String normalizeArabic(String input) {
  var text = unorm.nfc(foldLetterForms(input));
  text = text.replaceAll(tatweel, '').replaceAll(_invisible, '');
  text = text.replaceAll(_quranicSukun, sukun);
  _quranicTanween.forEach((from, to) => text = text.replaceAll(from, to));
  text = text.replaceAll(_quranicMarks, '');
  text = text.replaceAllMapped(
    _alifHamzaAbove,
    (m) => '$alifHamzaAbove${m[1]}',
  );
  text = text.replaceAllMapped(
    _alifHamzaBelow,
    (m) => '$alifHamzaBelow${m[1]}',
  );
  // Removing characters can bring a letter and a mark together.
  return unorm.nfc(text);
}
