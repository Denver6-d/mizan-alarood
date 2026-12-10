import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'meter_verses.dart';

void main() {
  test('every form has an id, in the order of the tables', () {
    final forms = meters.fold(0, (n, meter) => n + meter.forms.length);
    expect(MeterPatterns.formCount, forms);
  });

  test('symbols that no pattern has give nothing, and nothing is kept', () {
    expect(MeterPatterns.arud('0000'), isEmpty);
    expect(MeterPatterns.darb(''), isEmpty);
    expect(MeterPatterns.single('/'), isEmpty);
  });

  test('what comes back cannot be changed', () {
    final symbols = analyzeVerse(
      knownVerses.first.sadr,
      knownVerses.first.ajuz,
    ).best!.sadrReading.symbols;
    final found = MeterPatterns.arud(symbols);
    expect(found, isNotEmpty);
    expect(() => found.removeLast(), throwsUnsupportedError);
    expect(identical(found, MeterPatterns.arud(symbols)), isTrue);
  });

  group('every match of the engine is made of these patterns', () {
    for (final verse in knownVerses) {
      test('${verse.meter}: ${verse.sadr}', () {
        final analysis = analyzeVerse(verse.sadr, verse.ajuz);
        expect(analysis.candidates, isNotEmpty);
        for (final c in analysis.candidates) {
          final sadr = c.sadrReading.symbols;
          if (c.ajuzReading == null) {
            final line = MeterPatterns.single(sadr).where(
              (p) => identical(p.form, c.form) && p.entry == c.darbNumber - 1,
            );
            expect(line, isNotEmpty, reason: '$c');
            expect(line.first.role, PatternRole.single);
            expect(line.map((p) => p.cost), contains(c.cost));
            continue;
          }
          final ajuz = c.ajuzReading!.symbols;
          final second = MeterPatterns.darb(ajuz).where(
            (p) =>
                identical(p.form, c.form) &&
                p.group == c.arudNumber - 1 &&
                p.entry == c.darbNumber - 1,
          );
          expect(second, isNotEmpty, reason: '$c');
          final first = c.isMusarra
              ? MeterPatterns.darb(sadr).where(
                  (p) =>
                      identical(p.form, c.form) &&
                      p.group == c.arudNumber - 1 &&
                      p.entry == c.darbNumber - 1,
                )
              : MeterPatterns.arud(sadr).where(
                  (p) =>
                      identical(p.form, c.form) && p.group == c.arudNumber - 1,
                );
          expect(first, isNotEmpty, reason: '$c');
          // The cost of a match is the cost of its two halves.
          final costs = {
            for (final a in first)
              for (final b in second) a.cost + b.cost,
          };
          expect(costs, contains(c.cost), reason: '$c');
          for (final p in [...first, ...second]) {
            expect(p.meter, same(c.meter));
            expect(p.formId, lessThan(MeterPatterns.formCount));
            expect(p.feet, hasLength(p.variants.length));
            expect(p.variants.map((v) => v.symbols).join(), p.symbols);
          }
        }
      });
    }
  });
}
