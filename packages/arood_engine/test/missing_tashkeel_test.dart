import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'meter_verses.dart';
import 'verses.dart';

/// The words of [half] that lack tashkeel, as written.
List<String> missingIn(String half) {
  final words = const AroodiWriter().convertHalf(half).words;
  return [for (final index in missingTashkeelWords(half)) words[index]];
}

void main() {
  group('the cases of the specification', () {
    test('a long vowel settles the vowel before it', () {
      expect(missingTashkeelWords('قَلْبي'), isEmpty);
    });

    test('a bare word is missing', () {
      expect(missingTashkeelWords('ذكرى'), [0]);
    });

    test('only the bare words of a half are named', () {
      expect(missingTashkeelWords('قِفَا نَبْكِ من ذكرى حَبِيبٍ ومنزل'), [
        2,
        3,
        5,
      ]);
    });

    test('the indexes count the words as the writer does', () {
      const half = 'قِفَا نَبْكِ من ذكرى حَبِيبٍ ومنزل';
      expect(missingIn(half), ['من', 'ذكرى', 'ومنزل']);
    });
  });

  group('fully diacritized verses have nothing missing', () {
    final halves = <String>{
      for (final verse in sampleVerses) ...[verse.sadr, verse.ajuz],
      for (final verse in verses) ...[verse.sadr, verse.ajuz],
      for (final verse in knownVerses) ...[verse.sadr, verse.ajuz],
    }..remove('');

    test('there are verses to check', () {
      expect(halves.length, greaterThan(100));
    });

    for (final half in halves) {
      test(half, () => expect(missingIn(half), isEmpty));
    }
  });

  group('what is never missing', () {
    void none(String text) =>
        test(text, () => expect(missingIn(text), isEmpty));

    group('a sukun left out after a moving letter', () {
      none('مَنزِلِ');
      none('بَيتٌ');
      none('كَتَبَ');
      none('مِن');
      none('يَومَ');
      none('وَعدٌ');
    });

    group('a long vowel and the letter before it', () {
      none('قال');
      none('في');
      none('ما');
      none('حَبيبٍ');
      none('يَقولُ');
      none('قالوا');
      none('عَلى');
      none('حَتّى');
      none('هُدىً');
      none('كِتاباً');
      none('دُنيا');
    });

    group('a ة and the letter before it', () {
      none('مَدْرَسة');
      none('قَريةٍ');
    });

    group('the article and the hamzat al-wasl', () {
      none('الْقَمَرُ');
      none('القَمَرُ');
      none('الشَّمسُ');
      none('النّاسِ');
      none('الَّذي');
      none('وَالقَمَرِ');
      none('والقَمَرِ');
      none('لِلقَمَرِ');
      none('لِلشَّمسِ');
      none('وَالشَّمسِ');
      none('واتَّقوا');
      none('ابْنُ');
      none('ابنُ');
      none('اسْتَغْفِرْ');
      none('ٱلْحَمْدُ');
    });

    group('the name الله', () {
      none('اللهِ');
      none('واللهِ');
      none('بِاللهِ');
      none('لله');
      none('اللهمَّ');
    });

    group('a hamza under its alif', () {
      none('إلى');
      none('إنَّ');
    });

    group('a root letter that looks like a proclitic, its sukun left out', () {
      none('وَعدٌ');
      none('بَينَ');
      none('فَوقَ');
      none('كَيفَ');
      none('لَيلٌ');
    });

    group('a letter alone', () {
      none('و');
    });
  });

  group('what is missing', () {
    void missing(String text) =>
        test(text, () => expect(missingIn(text), [text]));

    group('the first letter of a word', () {
      missing('من');
      missing('ذكرى');
      missing('كتب');
      missing('لم');
      missing('له');
      missing('أنَّ');
    });

    group('a bare proclitic, whatever follows it', () {
      missing('ومنزل');
      missing('فكتب');
      missing('ومَنْزِلِ');
      missing('فحَوْمَلِ');
      missing('بقَلْبٍ');
      missing('كمَا');
      missing('للقَمَرِ');
      missing('ولَمْ');
    });

    group('a bare letter before a sakin one', () {
      missing('وَمنْزِلِ');
      missing('فَقلْتُ');
      missing('بِقلْبٍ');
      missing('مُستّقِرٌّ');
    });

    group('a letter after a sakin or a bare letter', () {
      missing('كَتب');
      missing('مَنزل');
      missing('عَبْد');
      missing('دَلْو');
      missing('القمر');
      missing('الشمس');
      missing('للقمر');
    });

    group('a doubled letter with no vowel', () {
      missing('رَدّ');
      missing('إنّ');
    });

    group('a hamza written as a plain alif', () {
      missing('الى');
      missing('اذا');
      missing('انا');
      missing('ان');
      missing('امَلٌ');
    });
  });

  group('the text around the words', () {
    test('an empty half has nothing missing', () {
      expect(missingTashkeelWords(''), isEmpty);
      expect(missingTashkeelWords('  '), isEmpty);
    });

    test('punctuation and tatweel do not move the indexes', () {
      expect(missingTashkeelWords('قِفَا، نَبْكِ: مـن'), [2]);
    });

    test('a decomposed hamza is read as its letter', () {
      // Alif followed by a combining hamza below, then a bare lam and ى.
      expect(missingTashkeelWords('إلى'), isEmpty);
    });
  });
}
