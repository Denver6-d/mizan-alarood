// Whole verses, one per meter. The expected symbols of each half are derived
// from the feet of its meter (see verses.dart), not from what the engine
// prints.
import 'package:test/test.dart';

import 'support.dart';
import 'verses.dart';

void main() {
  group('reading symbols off a foot', () {
    // The textbook value of every foot used by the verses below.
    const feet = <String, String>{
      'فَعُولُنْ': '//0/0',
      'فَعُولُ': '//0/',
      'مَفَاعِيلُنْ': '//0/0/0',
      'مَفَاعِلُنْ': '//0//0',
      'مُسْتَفْعِلُنْ': '/0/0//0',
      'مُتَفْعِلُنْ': '//0//0',
      'فَاعِلُنْ': '/0//0',
      'فَعِلُنْ': '///0',
      'مُتَفَاعِلُنْ': '///0//0',
      'مُتْفَاعِلُنْ': '/0/0//0',
      'مُفَاعَلَتُنْ': '//0///0',
      'مُفَاعَلْتُنْ': '//0/0/0',
      'فَاعِلَاتُنْ': '/0//0/0',
      'فَعِلَاتُنْ': '///0/0',
    };
    feet.forEach((foot, symbols) {
      test(foot, () => expect(symbolsOfFoot(foot), symbols));
    });

    test('covers every foot used by the verses', () {
      final used = {
        for (final verse in verses) ...verse.sadrFeet,
        for (final verse in verses) ...verse.ajuzFeet,
      };
      expect(feet.keys, containsAll(used));
    });
  });

  test('every required meter has a verse', () {
    expect(
      verses.map((verse) => verse.meter).toSet(),
      containsAll([
        'الطويل',
        'البسيط',
        'الكامل',
        'الوافر',
        'الخفيف',
        'الرمل',
        'الرجز',
        'المتقارب',
      ]),
    );
  });

  for (final verse in verses) {
    group('${verse.meter} (${verse.poet}): ${verse.sadr}', () {
      final result = writer.convertVerse(sadr: verse.sadr, ajuz: verse.ajuz);

      test('sadr scans on ${verse.sadrFeet.join(' ')}', () {
        final expected = symbolsOfFeet(verse.sadrFeet); // VERIFY
        expect(
          result.sadr.symbols,
          expected,
          reason: 'arudi writing: ${result.sadr.aroodiText}',
        );
      });

      test('ajuz scans on ${verse.ajuzFeet.join(' ')}', () {
        final expected = symbolsOfFeet(verse.ajuzFeet); // VERIFY
        expect(
          result.ajuz.symbols,
          expected,
          reason: 'arudi writing: ${result.ajuz.aroodiText}',
        );
      });

      final sadrText = verse.sadrText;
      if (sadrText != null) {
        test('sadr is written $sadrText', () {
          expect(result.sadr.aroodiText, sadrText); // VERIFY
        });
      }

      test('raises the expected notes', () {
        expect(rulesOf(result.sadr), verse.sadrNotes);
        expect(rulesOf(result.ajuz), verse.ajuzNotes);
      });

      test('symbols match the units of the default reading', () {
        for (final half in [result.sadr, result.ajuz]) {
          expect(half.symbols, hasLength(half.defaultReading.units.length));
          expect(half.symbols, matches(RegExp(r'^[/0]+$')));
          expect(half.readings().first.symbols, half.symbols);
        }
      });
    });
  }
}
