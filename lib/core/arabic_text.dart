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
