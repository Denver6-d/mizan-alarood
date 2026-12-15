// Letters written in other code points than the Arabic block's: Persian ی
// and ک, and the Arabic presentation forms a PDF gives. A verse typed with
// them is the verse typed plainly.
import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'meter_verses.dart';
import 'verses.dart';

const String _farsiYeh = 'ی';
const String _keheh = 'ک';

/// The letters of U+FE80 to U+FEF4 in order, each with how many forms it
/// has there: written out here, not taken from the tables the engine uses.
const String _letterForms =
    'ء1 آ2 أ2 ؤ2 إ2 ئ4 ا2 ب4 ة2 ت4 ث4 ج4 ح4 خ4 د2 ذ2 ر2 ز2 س4 ش4 ص4 ض4 '
    'ط4 ظ4 ع4 غ4 ف4 ق4 ك4 ل4 م4 ن4 ه4 و2 ى2 ي4';

/// Each presentation form of U+FE80 to U+FEF4 with its letter.
final Map<int, String> _letterOfForm = () {
  final out = <int, String>{};
  var code = 0xFE80;
  for (final entry in _letterForms.split(' ')) {
    final letter = entry.substring(0, entry.length - 1);
    final count = int.parse(entry.substring(entry.length - 1));
    for (var n = 0; n < count; n++) {
      out[code++] = letter;
    }
  }
  return out;
}();

/// [text] with every ي and ك written as a Persian keyboard writes them.
String persian(String text) =>
    text.replaceAll('ي', _farsiYeh).replaceAll('ك', _keheh);

/// [text] with every letter written in a presentation form of it: each
/// letter in the last of its forms, whatever its place in the word.
String presentation(String text) {
  final formOf = <String, int>{};
  _letterOfForm.forEach((form, letter) => formOf[letter] = form);
  return String.fromCharCodes([
    for (final rune in text.runes) formOf[String.fromCharCode(rune)] ?? rune,
  ]);
}

/// Everything an analysis says, as text.
String told(VerseAnalysis a) => [
  a.sadr.normalizedText,
  a.ajuz.normalizedText,
  a.sadr.aroodiText,
  a.sadr.symbols,
  a.ajuz.aroodiText,
  a.ajuz.symbols,
  for (final c in a.candidates)
    '${c.meter.name} ${c.form.name} ${c.isMusarra} ${c.cost} '
        '${c.sadrFeet.map((f) => f.symbols).join(' ')} | '
        '${c.ajuzFeet.map((f) => f.symbols).join(' ')}',
  '${a.breakReport?.meter.name} ${a.breakReport?.form.name}',
  '${a.qafiya?.text} ${a.qafiya?.rawi.letter} ${a.qafiya?.label}',
].join('\n');

String toldHalf(HalfAnalysis a) => [
  a.writing.normalizedText,
  a.writing.aroodiText,
  a.writing.symbols,
  for (final c in a.candidates) '${c.meter.name} ${c.form.name} ${c.cost}',
  '${a.qafiya?.text} ${a.qafiya?.rawi.letter}',
].join('\n');

void main() {
  group('the letters of other keyboards and of PDFs', () {
    test('Persian ی and ک are ي and ك', () {
      expect(foldLetterForms('$_keheh$_farsiYehف'), 'كيف');
      expect(normalizeArabic('$_keheh$_farsiYehف'), 'كيف');
      expect(normalizeArabic('كَ$_farsiYehْفَ'), 'كَيْفَ');
    });

    test('every presentation form of a letter is that letter', () {
      expect(_letterOfForm.length, 0xFEF5 - 0xFE80);
      _letterOfForm.forEach((form, letter) {
        expect(
          foldLetterForms(String.fromCharCode(form)),
          letter,
          reason: 'U+${form.toRadixString(16).toUpperCase()}',
        );
      });
    });

    test('a ligature is its letters: ﻻ is لا and ﷲ is الله', () {
      expect(foldLetterForms('ﻻ'), 'لا');
      expect(foldLetterForms('ﻼ'), 'لا');
      expect(foldLetterForms('ﻷ'), 'لأ');
      expect(foldLetterForms('ﻹ'), 'لإ');
      expect(foldLetterForms('ﻵ'), 'لآ');
      expect(foldLetterForms('ﷲ'), 'الله');
      expect(foldLetterForms('ﰀ'), 'ئج');
      expect(foldLetterForms('ﷺ'), 'صلى الله عليه وسلم');
      // The ligature of ریال is spelt with a Persian ی.
      expect(foldLetterForms('﷼'), 'ريال');
    });

    test('a mark on its own joins the letter before it', () {
      // The standard decomposes it to a space and the mark.
      expect(foldLetterForms('كﹶتﹶبﹶ'), 'كَتَبَ');
      expect(foldLetterForms('كتابﹲ'), 'كتابٌ');
      expect(foldLetterForms('ربﱞ'), 'ربٌّ');
      // On a tatweel, which the normalizer then drops.
      expect(normalizeArabic('كﹷتب'), 'كَتب');
    });

    test('nothing else is touched', () {
      // Not NFKC of the whole text: these have compatibility
      // decompositions too, outside the Arabic presentation forms.
      for (final text in [
        'قِفَا نَبْكِ',
        'abc ﬁ ① ½ Ｆ ｶ',
        '٣ ۳ ، ؛ ؟',
        'پ چ گ ژ',
        'ٱلرَّحْمَٰنُ',
        '﴾ ﴿',
      ]) {
        expect(foldLetterForms(text), text, reason: text);
      }
      // U+FEFF ends the block, and is no letter: it is dropped as before.
      expect(foldLetterForms('﻿'), '﻿');
      expect(normalizeArabic('قل﻿ب'), 'قلب');
    });

    test('folding twice changes nothing more', () {
      final once = foldLetterForms(
        presentation(persian('كَيْفَ لَا يَبْكِي ﷲ ﻻ')),
      );
      expect(foldLetterForms(once), once);
    });
  });

  group('a verse typed with them gives the analysis of the plain one', () {
    test('the helpers do write the verse in other code points', () {
      final plain = verses.first.sadr;
      expect(persian('كيف'), isNot('كيف'));
      final formed = presentation(plain);
      expect(formed, isNot(plain));
      // No letter of the Arabic block is left in it.
      expect(RegExp('[ء-ي]').hasMatch(formed), isFalse);
    });

    for (final verse in verses) {
      test('${verse.meter} (${verse.poet}): ${verse.sadr}', () {
        final plain = told(analyzeVerse(verse.sadr, verse.ajuz));
        expect(
          told(analyzeVerse(persian(verse.sadr), persian(verse.ajuz))),
          plain,
        );
        expect(
          told(
            analyzeVerse(presentation(verse.sadr), presentation(verse.ajuz)),
          ),
          plain,
        );
      });
    }

    test('every known verse, in each of the sixteen meters', () {
      for (final verse in knownVerses) {
        final plain = told(analyzeVerse(verse.sadr, verse.ajuz));
        final typed = told(
          analyzeVerse(
            presentation(persian(verse.sadr)),
            presentation(persian(verse.ajuz)),
          ),
        );
        expect(typed, plain, reason: verse.sadr);
      }
    });

    test('the text a PDF gives: shaped letters, لا and الله as ligatures', () {
      // قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ, each letter in the
      // form of its place in the word.
      const sadr =
          'ﻗِﻔَﺎ ﻧَﺒْﻚِ '
          'ﻣِﻦْ ﺫِﻛْﺮَﻯ '
          'ﺣَﺒِﻴﺐٍ '
          'ﻭَﻣَﻨْﺰِﻝِ';
      const ajuz =
          'ﺑِﺴِﻘْﻂِ '
          'ﺍﻟﻠِّﻮَﻯ '
          'ﺑَﻴْﻦَ '
          'ﺍﻟﺪَّﺧُﻮﻝِ '
          'ﻓَﺤَﻮْﻣَﻞِ';
      final plain = analyzeVerse(verses.first.sadr, verses.first.ajuz);
      final typed = analyzeVerse(sadr, ajuz);
      expect(told(typed), told(plain));
      expect(typed.best!.meter.name, 'الطويل');

      // لا and الله, unmarked as a ligature leaves them.
      final labid = analyzeVerse(
        'إِنَّ تَقْوَى رَبِّنَا خَيْرُ نَفَلْ',
        'وَبِإِذْنِ الله رَيْثِي وَعَجَلْ',
      );
      final ligature = analyzeVerse(
        'إِنَّ تَقْوَى رَبِّنَا خَيْرُ نَفَلْ',
        'وَبِإِذْنِ ﷲ رَيْثِي وَعَجَلْ',
      );
      expect(told(ligature), told(labid));

      final la = analyzeVerse(
        'لا تَعْذُلِيهِ فَإِنَّ الْعَذْلَ يُولِعُهُ',
        'قَدْ قُلْتِ حَقًّا وَلَكِنْ لَيْسَ يَسْمَعُهُ',
      );
      final laLigature = analyzeVerse(
        'ﻻ تَعْذُلِيهِ فَإِنَّ الْعَذْلَ يُولِعُهُ',
        'قَدْ قُلْتِ حَقًّا وَلَكِنْ لَيْسَ يَسْمَعُهُ',
      );
      expect(told(laLigature), told(la));
    });

    test('a half on its own, and the words left without marks', () {
      const half = 'يَا لَيْتَنِي فِيهَا جَذَعْ';
      expect(
        toldHalf(analyzeHalf(presentation(persian(half)))),
        toldHalf(analyzeHalf(half)),
      );
      const unmarked = 'ملك يَبْكِي كليب';
      expect(missingTashkeelWords(unmarked), [0, 2]);
      expect(missingTashkeelWords(persian(unmarked)), [0, 2]);
      expect(missingTashkeelWords(presentation(unmarked)), [0, 2]);
    });
  });
}
