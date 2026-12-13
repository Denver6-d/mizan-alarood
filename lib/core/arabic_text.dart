/// Writing numbers and symbols inside Arabic text. Pure Dart.
library;

/// The Arabic-Indic digits, from zero to nine.
const String _arabicIndic = '٠١٢٣٤٥٦٧٨٩';
final RegExp _westernDigit = RegExp('[0-9]');

/// [value] with every Western digit written as an Arabic-Indic one: 8 is ٨.
///
/// For numbers in Arabic prose only: never for the symbols of a scansion
/// ("/" and "0"), and never for a version number.
String arabicDigits(Object value) => value.toString().replaceAllMapped(
  _westernDigit,
  (match) => _arabicIndic[match[0]!.codeUnitAt(0) - 0x30],
);

/// [text] set apart as a left-to-right island inside right-to-left text, so
/// that the bidirectional algorithm keeps its characters in the order they
/// are written: "//0/0" is never shown as "0/0//".
///
/// For runs of symbols in plain text (what is shared, what is read out). On
/// screen such a run is a widget of its own; see MonoText.
String ltrIsolate(String text) => '\u2066$text\u2069';

/// [value] in Arabic-Indic digits, its thousands set apart by the Arabic
/// thousands separator: 4817 is ٤٬٨١٧.
String arabicNumber(int value) {
  final digits = value.abs().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('٬');
    grouped.write(digits[i]);
  }
  return arabicDigits('${value < 0 ? '-' : ''}$grouped');
}

/// The forms a counted noun takes after a number, as Arabic counts: one
/// (بيت واحد), two (بيتان), three to ten (٣ أبيات), eleven to ninety-nine
/// (١٢ بيتاً), and a round hundred or thousand (١٠٠ بيت). The ending of
/// the number decides: ١١٥ بيتاً, ١٠٣ أبيات.
class CountedNoun {
  const CountedNoun({
    required this.one,
    required this.two,
    required this.few,
    required this.many,
    required this.hundreds,
  });

  final String one;
  final String two;

  /// After three to ten: the plural.
  final String few;

  /// After eleven to ninety-nine: the singular, as an accusative.
  final String many;

  /// After a hundred, a thousand and the like: the singular, genitive.
  final String hundreds;

  /// [count] of the noun, in words where Arabic writes it so and in
  /// Arabic-Indic digits otherwise.
  String count(int count) {
    if (count == 1) return one;
    if (count == 2) return two;
    final rest = count % 100;
    final noun = switch (rest) {
      >= 3 && <= 10 => few,
      >= 11 => many,
      _ => count < 100 ? few : hundreds,
    };
    return '${arabicNumber(count)} $noun';
  }
}

/// A size of a file, as the library shows it: ٤٠ ك.ب, ٢٫٧ م.ب.
String arabicFileSize(int bytes) {
  const kib = 1024;
  const mib = 1024 * 1024;
  if (bytes < mib) {
    final kb = (bytes / kib).round().clamp(1, 1023);
    return '${arabicNumber(kb)} ك.ب';
  }
  final tenths = (bytes / mib * 10).round();
  final whole = tenths ~/ 10;
  final fraction = tenths % 10;
  return '${arabicNumber(whole)}${fraction == 0 ? '' : '٫${arabicDigits(fraction)}'} م.ب';
}
