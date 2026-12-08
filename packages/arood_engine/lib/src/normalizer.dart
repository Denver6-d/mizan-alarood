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

const String _marks = '\u064B-\u0652\u0670';
final RegExp _alifHamzaAbove = RegExp('$alif([$_marks]*)$hamzaAbove');
final RegExp _alifHamzaBelow = RegExp('$alif([$_marks]*)$hamzaBelow');

/// Rule 1: brings [input] to the form the rest of the engine works on.
///
/// * Unicode NFC.
/// * Alif followed by a combining hamza becomes أ / إ, even when a haraka sits
///   between the two.
/// * Tatweel and Quranic annotation marks are removed.
///
/// Hamza letters (أ إ ؤ ئ ء) are consonants and are never reduced to their
/// seats. Alif wasla (ٱ) and dagger alif are kept: both carry meaning.
String normalizeArabic(String input) {
  var text = unorm.nfc(input);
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
