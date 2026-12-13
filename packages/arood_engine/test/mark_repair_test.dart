// The repair of a verse that is marked in full and does not scan as it is
// marked: the same letters, the marks of the fewest words changed.
import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'guided_diacritizer_test.dart'
    show classesOf, qifaAjuz, qifaSadr, rowsOf, peaked;

/// What a diacritizer that knows the verse makes of its letters.
List<List<double>> rowsFor(String sadr, String ajuz) => [
  ...rowsOf(sadr),
  if (ajuz.isNotEmpty) ...[peaked(TashkeelClass.none), ...rowsOf(ajuz)],
];

String baseOf(String text) => TashkeelClass.split(text).base;

void expectRoundTrip(MarkRepair r) {
  final best = analyzeVerse(
    r.sadr,
    r.ajuz,
  ).candidates.firstWhere((c) => identical(c.meter, r.meter));
  expect(identical(best.form, r.form), isTrue);
  expect(best.sadrReading.symbols, r.sadrSymbols);
  expect(best.ajuzReading?.symbols ?? '', r.ajuzSymbols);
  expect(missingTashkeelWords(r.sadr), isEmpty);
  expect(missingTashkeelWords(r.ajuz), isEmpty);
}

void main() {
  final probs = rowsFor(qifaSadr, qifaAjuz);
  // نَبْكِ with a fatha on its ب, and بَيْنَ with one on its ي.
  final wrongSadr = qifaSadr.replaceFirst('نَبْكِ', 'نَبَكِ');
  final wrongAjuz = qifaAjuz.replaceFirst('بَيْنَ', 'بَيَنَ');

  test('the verses of these tests do not scan as they are marked', () {
    expect(analyzeVerse(qifaSadr, qifaAjuz).best!.meter.name, 'الطويل');
    expect(analyzeVerse(wrongSadr, qifaAjuz).best, isNull);
    expect(analyzeVerse(qifaSadr, wrongAjuz).best, isNull);
    expect(baseOf(wrongSadr), baseOf(qifaSadr));
  });

  test('one word marked wrongly: its marks are changed, and nothing else', () {
    final r = MarkRepairer.find(wrongSadr, qifaAjuz, probs)!;
    expect(r.wordsChanged, 1);
    expect(r.sadrWords, [1]);
    expect(r.ajuzWords, isEmpty);
    expect(r.meter.name, 'الطويل');
    expect(r.form.name, 'تام');
    // The word is marked as it should be; the others are as typed, to the
    // letter.
    expect(classesOf(r.sadr), classesOf(qifaSadr));
    final typed = wrongSadr.split(' ');
    final repaired = r.sadr.split(' ');
    expect(repaired, hasLength(typed.length));
    for (var w = 0; w < typed.length; w++) {
      if (w != 1) expect(repaired[w], typed[w]);
    }
    expect(r.ajuz, qifaAjuz);
    expectRoundTrip(r);
  });

  test('in the second half as well', () {
    final r = MarkRepairer.find(qifaSadr, wrongAjuz, probs)!;
    expect(r.sadrWords, isEmpty);
    expect(r.ajuzWords, [2]);
    expect(r.sadr, qifaSadr);
    expect(classesOf(r.ajuz), classesOf(qifaAjuz));
    expectRoundTrip(r);
  });

  test('two words, one in each half: both, when two may be changed', () {
    expect(
      MarkRepairer.find(
        wrongSadr,
        wrongAjuz,
        probs,
        settings: const RepairSettings(maxWords: 1),
      ),
      isNull,
    );
    final r = MarkRepairer.find(
      wrongSadr,
      wrongAjuz,
      probs,
      settings: const RepairSettings(maxWords: 2),
    )!;
    expect(r.wordsChanged, 2);
    expect(r.sadrWords, [1]);
    expect(r.ajuzWords, [2]);
    expect(classesOf(r.sadr), classesOf(qifaSadr));
    expect(classesOf(r.ajuz), classesOf(qifaAjuz));
    expectRoundTrip(r);
  });

  test('two words of one half', () {
    final sadr = wrongSadr.replaceFirst('حَبِيبٍ', 'حَبْيبٍ');
    expect(analyzeVerse(sadr, qifaAjuz).best, isNull);
    final r = MarkRepairer.find(
      sadr,
      qifaAjuz,
      probs,
      settings: const RepairSettings(maxWords: 2),
    )!;
    expect(r.sadrWords, [1, 4]);
    expect(r.ajuzWords, isEmpty);
    expect(r.meter.name, 'الطويل');
    expectRoundTrip(r);
  });

  test('the fewest words: one where one is enough', () {
    final r = MarkRepairer.find(
      wrongSadr,
      qifaAjuz,
      probs,
      settings: const RepairSettings(maxWords: 3),
    )!;
    expect(r.wordsChanged, 1);
  });

  test('only marks change, never letters', () {
    for (final (sadr, ajuz) in [
      (wrongSadr, qifaAjuz),
      (qifaSadr, wrongAjuz),
      (wrongSadr, wrongAjuz),
    ]) {
      final r = MarkRepairer.find(sadr, ajuz, probs)!;
      expect(baseOf(r.sadr), baseOf(sadr));
      expect(baseOf(r.ajuz), baseOf(ajuz));
    }
  });

  test('a verse that scans as it is has no repair', () {
    expect(MarkRepairer.find(qifaSadr, qifaAjuz, probs), isNull);
  });

  test('a verse no marking of which scans has none', () {
    // Two words short: no marks make up for them.
    const sadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى';
    final rows = rowsFor(sadr, qifaAjuz);
    expect(analyzeVerse(sadr, qifaAjuz).best, isNull);
    expect(MarkRepairer.find(sadr, qifaAjuz, rows), isNull);
  });

  test('a single line', () {
    const line = 'قُلْتُ اذْهَبِي عَنْ دَارِنَا يَا هِنْدُ لَا';
    expect(analyzeVerse(line).best!.meter.name, 'الرجز');
    final wrong = line.replaceFirst('دَارِنَا', 'دَارْنَا');
    expect(analyzeVerse(wrong).best, isNull);
    final r = MarkRepairer.find(wrong, '', rowsFor(line, ''))!;
    expect(r.sadrWords, [3]);
    expect(r.ajuz, isEmpty);
    expect(r.meter.name, 'الرجز');
    expect(classesOf(r.sadr), classesOf(line));
  });

  test('rows that do not fit the text are refused', () {
    expect(
      () => MarkRepairer.find(wrongSadr, qifaAjuz, probs.sublist(1)),
      throwsArgumentError,
    );
  });

  test('the standard limits', () {
    const s = RepairSettings.standard;
    expect(s.maxWords, 2);
    expect(MeterBreak.nearDistance, 3);
    expect(MeterBreak.nearHalfDistance, 2);
  });
}
