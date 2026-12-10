// Which of its states the result screen is in: a sound verse, a broken one,
// or one that has to be vowelled first.
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';
import 'package:mizan_alarood/features/analyzer/result/result_models.dart';

import 'helpers.dart';

void main() {
  group('ResultState.select', () {
    ResultState select({
      required bool fits,
      required int words,
      required int missing,
    }) => ResultState.select(fits: fits, words: words, missing: missing);

    test('a verse that fits, fully vowelled, is valid', () {
      expect(select(fits: true, words: 10, missing: 0), ResultState.valid);
    });

    test('a verse that fits none, fully vowelled, is broken', () {
      expect(select(fits: false, words: 10, missing: 0), ResultState.broken);
    });

    test('a verse that fits with a few words bare is still valid', () {
      expect(select(fits: true, words: 10, missing: 1), ResultState.valid);
      expect(select(fits: true, words: 10, missing: 4), ResultState.valid);
    });

    test('more than 40% of the words bare: undiacritized, fit or not', () {
      expect(
        select(fits: true, words: 10, missing: 5),
        ResultState.undiacritized,
      );
      expect(
        select(fits: false, words: 10, missing: 5),
        ResultState.undiacritized,
      );
      expect(
        select(fits: true, words: 10, missing: 10),
        ResultState.undiacritized,
      );
    });

    test('the limit is more than 40%, not 40%', () {
      expect(ResultState.missingLimit, 0.4);
      expect(select(fits: true, words: 5, missing: 2), ResultState.valid);
      expect(
        select(fits: true, words: 5, missing: 3),
        ResultState.undiacritized,
      );
      expect(select(fits: true, words: 20, missing: 8), ResultState.valid);
      expect(
        select(fits: true, words: 20, missing: 9),
        ResultState.undiacritized,
      );
    });

    test('no meter fits and any word is bare: undiacritized, not broken', () {
      expect(
        select(fits: false, words: 10, missing: 1),
        ResultState.undiacritized,
      );
      expect(
        select(fits: false, words: 100, missing: 1),
        ResultState.undiacritized,
      );
    });

    test('nothing to scan is its own state', () {
      expect(select(fits: false, words: 0, missing: 0), ResultState.empty);
    });
  });

  group('the state of an analyzed verse', () {
    test('valid', () {
      final view = analyzeToView(qifaSadr, qifaAjuz);
      expect(view.state, ResultState.valid);
      expect(view.hasMissingBanner, isFalse);
      expect(view.missingCount, 0);
      expect(view.wordCount, 11);
      expect(view.firstMissing, isNull);
    });

    test('broken', () {
      final view = analyzeToView(brokenSadr, qifaAjuz);
      expect(view.state, ResultState.broken);
      expect(view.hasMissingBanner, isFalse);
      expect(view.missingCount, 0);
    });

    test('valid, with a banner for the bare words', () {
      // «انَا» for «أَنَا»: the alif can only be a hamza, so the verse still
      // reads as it should.
      final view = analyzeToView(
        'انَا الَّذِي نَظَرَ الْأَعْمَى إِلَى أَدَبِي',
        'وَأَسْمَعَتْ كَلِمَاتِي مَنْ بِهِ صَمَمُ',
      );
      expect(view.fits, isTrue);
      expect(view.state, ResultState.valid);
      expect(view.hasMissingBanner, isTrue);
      expect(view.missingWords, ['انَا']);
      expect(view.firstMissing, (half: 0, word: 0));
      expect(view.missingSentence, 'كلمة واحدة من 11 تحتاج إلى تشكيل.');
    });

    test('undiacritized: a bare word that keeps the verse from fitting', () {
      final view = analyzeToView(
        'قفا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ',
        qifaAjuz,
      );
      expect(view.fits, isFalse);
      expect(view.missingWords, ['قفا']);
      expect(view.state, ResultState.undiacritized);
    });

    test('undiacritized, not broken: a proclitic left bare', () {
      final view = analyzeToView(
        qifaSadr,
        'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فحَوْمَلِ',
      );
      expect(view.fits, isFalse);
      expect(view.missingWords, ['فحَوْمَلِ']);
      expect(view.state, ResultState.undiacritized);
      expect(view.firstMissing, (half: 1, word: 4));
    });

    test('undiacritized: most of the verse is bare', () {
      final view = analyzeToView('قفا نبك من ذكرى حبيب ومنزل', qifaAjuz);
      expect(view.state, ResultState.undiacritized);
      expect(view.hasMissingBanner, isFalse);
      expect(view.missingCount, greaterThan(view.wordCount * 0.4));
      expect(view.firstMissing, (half: 0, word: 0));
    });

    test('undiacritized: it fits none, and a word is bare', () {
      // «من» for «مِنْ» changes nothing, but «حَبِبٍ» breaks the half.
      final view = analyzeToView(
        'قِفَا نَبْكِ من ذِكْرَى حَبِبٍ وَمَنْزِلِ',
        qifaAjuz,
      );
      expect(view.fits, isFalse);
      expect(view.missingWords, ['من']);
      expect(view.missingCount, lessThan(view.wordCount * 0.4));
      expect(view.state, ResultState.undiacritized);
      expect(view.firstMissing, (half: 0, word: 2));
    });

    test('the first bare word may be in the second half', () {
      final view = analyzeToView(
        qifaSadr,
        'بِسِقْطِ اللِّوَى بَيْنَ الدخول فَحَوْمَلِ',
      );
      expect(view.missingWords, ['الدخول']);
      expect(view.firstMissing, (half: 1, word: 3));
    });

    test('empty', () {
      expect(analyzeToView('', '').state, ResultState.empty);
      expect(analyzeToView('abc', '123').state, ResultState.empty);
    });
  });
}
