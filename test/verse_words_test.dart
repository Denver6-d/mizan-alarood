import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/features/analyzer/input/verse_draft.dart';
import 'package:mizan_alarood/features/analyzer/verse_text.dart';
import 'package:mizan_alarood/features/analyzer/verse_words.dart';

import 'helpers.dart';

/// The words of [text] as [wordRanges] cuts them.
List<String> cut(String text) => [
  for (final range in wordRanges(text)) text.substring(range.start, range.end),
];

void main() {
  group('wordRanges', () {
    test('cuts at spaces and punctuation', () {
      expect(cut('قِفَا نَبْكِ، مِنْ'), ['قِفَا', 'نَبْكِ', 'مِنْ']);
      expect(cut('  قِفَا   نَبْكِ  '), ['قِفَا', 'نَبْكِ']);
      expect(cut(''), isEmpty);
      expect(cut(' ، . '), isEmpty);
    });

    test('a tatweel does not end a word, anything else foreign does', () {
      expect(cut('مـــن ذكرى'), ['مـــن', 'ذكرى']);
      expect(cut('منabcذكرى'), ['من', 'ذكرى']);
      expect(cut('من1ذكرى'), ['من', 'ذكرى']);
    });

    test('marks with no letter before them are no word', () {
      expect(cut('َُ من'), ['من']);
    });

    test('counts the words as the engine does', () {
      final halves = [
        qifaSadr,
        qifaAjuz,
        brokenSadr,
        'قِفَا نَبْكِ من ذكرى حَبِيبٍ ومنزل',
        'أَلَا، لَيْتَ شِعْرِي: هَلْ أَبِيتَنَّ لَيْلَةً؟',
        'مـــن ذكرى',
        'منabcذكرى 12 حبيب',
        for (final verse in engine.sampleVerses) ...[verse.sadr, verse.ajuz],
      ];
      for (final half in halves) {
        final words = const engine.AroodiWriter().convertHalf(half).words;
        expect(cut(half), hasLength(words.length), reason: half);
      }
    });
  });

  group('cursorInWord', () {
    test('stands after the first letter of the word', () {
      const text = 'قِفَا نَبْكِ من ذكرى';
      final cursor = cursorInWord(text, 2)!;
      expect(text.substring(0, cursor), 'قِفَا نَبْكِ م');
      expect(cursorInWord(text, 3), text.indexOf('ذ') + 1);
    });

    test('and after the marks that letter already has', () {
      const text = 'مَّنزل';
      expect(cursorInWord(text, 0), 3);
    });

    test('is null for a word the text does not have', () {
      expect(cursorInWord('من ذكرى', 2), isNull);
      expect(cursorInWord('من ذكرى', -1), isNull);
      expect(cursorInWord('', 0), isNull);
    });
  });

  group('VerseDraft.atWord', () {
    const verse = VerseText('قِفَا من', 'ذكرى حَبِيبٍ');

    test('puts the cursor in the word of the half it names', () {
      final first = VerseDraft.atWord(verse, half: 0, word: 1);
      expect(first.half, 0);
      expect(first.cursor, verse.sadr.indexOf('م') + 1);

      final second = VerseDraft.atWord(verse, half: 1, word: 0);
      expect(second.half, 1);
      expect(second.cursor, 1);
    });

    test('falls back to the end of the half', () {
      expect(
        VerseDraft.atWord(verse, half: 0, word: 9).cursor,
        verse.sadr.length,
      );
      expect(VerseDraft.atWord(verse, half: 1).cursor, verse.ajuz.length);
    });
  });
}
