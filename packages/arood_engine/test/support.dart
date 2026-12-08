import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

const AroodiWriter writer = AroodiWriter();

/// Characters that are awkward to type or to tell apart in source code.
final String alifWasla = String.fromCharCode(0x0671);
final String daggerAlif = String.fromCharCode(0x0670);
final String tatweel = String.fromCharCode(0x0640);
final String hamzaAbove = String.fromCharCode(0x0654);
final String hamzaBelow = String.fromCharCode(0x0655);
final String maddahAbove = String.fromCharCode(0x0653);

/// Writes [text] as a first half.
HalfResult sadr(String text) => writer.convertHalf(text);

/// Writes [text] as a second half.
HalfResult ajuz(String text) =>
    writer.convertHalf(text, position: HalfPosition.ajuz);

/// The rules of the notes raised for [result], in order.
List<AmbiguityRule> rulesOf(HalfResult result) => [
  for (final note in result.ambiguities) note.rule,
];

/// The words that raised a note of [rule].
List<String> wordsNoted(HalfResult result, AmbiguityRule rule) => [
  for (final note in result.ambiguities)
    if (note.rule == rule) note.word,
];

/// Every reading of [result] as (arudi text, symbols), in order.
List<(String, String)> readingsOf(HalfResult result, {int max = 64}) => [
  for (final reading in result.readings(max: max))
    (reading.aroodiText, reading.symbols),
];

/// Checks the arudi text and the symbols of the default reading of [result].
void expectWriting(HalfResult result, String text, String symbols) {
  expect(result.aroodiText, text, reason: 'arudi text');
  expect(result.symbols, symbols, reason: 'symbols of "$text"');
}

/// Checks that [text], written as a first half, gives [expected] and
/// [symbols] and raises exactly the notes in [notes].
void check(
  String text,
  String expected,
  String symbols, {
  List<AmbiguityRule> notes = const [],
  HalfPosition position = HalfPosition.sadr,
}) {
  final result = writer.convertHalf(text, position: position);
  expectWriting(result, expected, symbols);
  expect(rulesOf(result), notes, reason: 'notes of "$text"');
}

/// [check], with [text] written as a second half.
void checkAjuz(
  String text,
  String expected,
  String symbols, {
  List<AmbiguityRule> notes = const [],
}) {
  check(text, expected, symbols, notes: notes, position: HalfPosition.ajuz);
}
