// The readings the guided search allows where the spelling of an unmarked
// verse is ambiguous: an alif typed bare for a hamza, a ya typed for an alif
// maqsura.
import 'package:arood_engine/arood_engine.dart';
import 'package:arood_engine/src/guided/guided_diacritizer.dart'
    show AlifRole, Wasl, alifRole, startsWithWasl, waslOf;
import 'package:test/test.dart';

import 'guided_diacritizer_test.dart' show peaked;

const _hamzas = 'أإ';

/// A verse as most people type it, with the rows a diacritizer gives it:
/// no marks, أ and إ typed ا, a final ى typed ي. Each letter's true mark is
/// the most probable, but for what the typing hides: the alif that stood
/// for a hamza is given no mark, and the ya that stood for an alif maqsura
/// a shadda with a fatha.
({String sadr, String ajuz, List<List<double>> probs}) typed(
  String sadr,
  String ajuz,
) {
  (String, List<List<double>>) half(String text) {
    final (:base, :classes) = TashkeelClass.split(text);
    final letters = StringBuffer();
    final rows = <List<double>>[];
    for (var i = 0; i < base.length; i++) {
      final last = i == base.length - 1 || base[i + 1] == ' ';
      if (_hamzas.contains(base[i])) {
        letters.write('ا');
        rows.add(peaked(TashkeelClass.none));
      } else if (base[i] == 'ى' && last) {
        letters.write('ي');
        rows.add(peaked(TashkeelClass.shaddaFatha));
      } else {
        letters.write(base[i]);
        rows.add(peaked(classes[i]));
      }
    }
    return (letters.toString(), rows);
  }

  final (s, sRows) = half(sadr);
  final (a, aRows) = half(ajuz);
  return (
    sadr: s,
    ajuz: a,
    probs: [...sRows, peaked(TashkeelClass.none), ...aRows],
  );
}

String baseOf(String text) => TashkeelClass.split(text).base;

void main() {
  const standard = GuidedSettings.standard;
  const reference = GuidedSettings.reference;

  group('a bare alif that may be a hamza', () {
    test('the words known to begin with a hamzat al-wasl', () {
      for (final word in [
        'الكتاب', 'الله', 'اليوم', 'الذي', 'الانام', //
        'ابن', 'ابنه', 'ابنة', 'اسم', 'اسمها', 'امرؤ', 'امراة', 'اثنان',
        'استقبال', 'استقامة', 'انتظار', 'اجتماع', 'انكسار',
      ]) {
        expect(startsWithWasl(word), isTrue, reason: word);
      }
      for (final word in [
        'اصبحت', 'انت', 'ان', 'اكرم', 'انطلق', 'اجتمع', 'اذهب', //
        'ابناء', 'اسماء', 'استاذ',
        // Written with ال, and not the article.
        'الا', 'الى', 'الي', 'اليك', 'اله', 'الهي', 'الم', 'الف', 'القى',
        'الوان',
      ]) {
        expect(startsWithWasl(word), isFalse, reason: word);
      }
    });

    test('whether a word that opens with an alif begins with a hamzat '
        'al-wasl', () {
      // Known to: the article, the nouns, استفعل, the masdars and what
      // follows them.
      for (final word in [
        'الكتاب', 'ابن', 'اسمها', 'استغفار', 'اجتماع', 'انتظار', 'انسجامها', //
        'ابتساما', 'ازدحام', 'اضطراب',
      ]) {
        expect(waslOf(word), Wasl.always, reason: word);
      }
      // A verb of the wasl by its letters, or a word with a hamza: انفعل،
      // افتعل، افعوعل، افعلّ، افعللّ and the imperative of the bare verb.
      for (final word in [
        'استغفر',
        'استطاعوا',
        'انطلق',
        'انطلقوا',
        'اجتمع',
        'ارتحلوا',
        'ازدهر', //
        'اصطبر', 'اخشوشن',
        'احمرت', 'اطمان', 'اكتب', 'اكتبوا', 'اذهبي', 'ارم', 'اصبح', 'انزلت',
        'اتصال',
      ]) {
        expect(waslOf(word), Wasl.maybe, reason: word);
      }
      // No pattern of the wasl: a hamza typed without its hamza.
      for (final word in [
        'اصبحت', 'اكرمت', 'اقبلت', 'انت', 'انتم', 'ان', 'اذا', 'الى', 'الا', //
        'اليك', 'اخذ', 'اسماء', 'ابناء', 'اخبار',
      ]) {
        expect(waslOf(word), Wasl.never, reason: word);
      }
    });

    test('where an alif may be one', () {
      expect(alifRole('اصبح', 0), AlifRole.initial);
      expect(alifRole('انطلق', 0), AlifRole.initial);
      expect(alifRole('اصبحت', 0), AlifRole.hamza);
      expect(alifRole('ان', 0), AlifRole.hamza);
      expect(alifRole('الكتاب', 0), AlifRole.none);
      expect(alifRole('استغفر', 0), AlifRole.initial);
      expect(alifRole('استغفار', 0), AlifRole.none);
      // After the article, with or without what comes before it.
      expect(alifRole('الانام', 2), AlifRole.afterArticle);
      expect(alifRole('بالاندلس', 3), AlifRole.afterArticle);
      expect(alifRole('والارض', 3), AlifRole.afterArticle);
      expect(alifRole('للانام', 2), AlifRole.afterArticle);
      expect(alifRole('الكتاب', 4), AlifRole.none);
      // A noun of the wasl after the article: الِاسْم، الِافْتِعَال.
      expect(alifRole('الاسم', 2), AlifRole.none);
      expect(alifRole('والافتعال', 3), AlifRole.none);
      // The alif of a word that follows و or ف is left as it is.
      expect(alifRole('واصبحت', 1), AlifRole.none);
      // An alif that ends its word is a long vowel.
      expect(alifRole('الا', 2), AlifRole.none);
      expect(alifRole('ما', 1), AlifRole.none);
    });

    test('at the start of a word: read as a hamza where the meter asks '
        'for it', () {
      // لَةَ أَصْبَحَتْ is مُتَفَاعِلُنْ; with the alif dropped as a hamzat
      // al-wasl it would be the rare مُفَاعِلُنْ.
      final v = typed(
        'كَفْكِفْ دُمُوعَكَ وَانْسَحِبْ يَا عَنْتَرَهْ',
        'فَدُمُوعُ عَبْلَةَ أَصْبَحَتْ مُسْتَعْمَرَهْ',
      );
      expect(v.ajuz, 'فدموع عبلة اصبحت مستعمره');

      final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
      expect(r.confidence, GuidedConfidence.certain);
      final best = r.best!;
      expect(best.meter.name, 'الكامل');
      expect(best.ajuz, contains('أَصْبَحَتْ'));
      // Nothing else of what was typed is changed.
      expect(baseOf(best.sadr), v.sadr);
      expect(baseOf(best.ajuz), v.ajuz.replaceFirst('اصبحت', 'أصبحت'));
      // The alif of وانسحب is a hamzat al-wasl, and stays one.
      expect(best.sadr, contains('وَانْسَحِبْ'));

      // Without the rule the alif is dropped, at the cost of the rare foot.
      final old = GuidedDiacritizer.analyze(
        v.sadr,
        v.ajuz,
        v.probs,
        settings: reference,
      );
      expect(old.best!.ajuz, contains('اصْبَحَتْ'));
      expect(best.cost, lessThan(old.best!.cost));
    });

    test('after the article: the lam is sakin and the alif a hamza', () {
      final v = typed(
        'أَبُنَيَّتِي لَا تَجْزَعِي',
        'كُلُّ الْأَنَامِ إِلَى ذَهَابِ',
      );
      expect(v.ajuz, 'كل الانام الي ذهاب');

      final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
      final best = r.best!;
      expect(best.meter.name, 'الكامل');
      expect(best.ajuz, contains('الْأَنَامِ'));
      // الى fits no pattern of the wasl: a hamza, written; its ya is the
      // alif maqsura of إلى.
      expect(best.ajuz, contains('إِلَى'));

      final old = GuidedDiacritizer.analyze(
        v.sadr,
        v.ajuz,
        v.probs,
        settings: reference,
      );
      expect(old.best?.meter.name, isNot('الكامل'));
    });

    test('a mark the user typed on the alif is kept as typed', () {
      final v = typed(
        'كَفْكِفْ دُمُوعَكَ وَانْسَحِبْ يَا عَنْتَرَهْ',
        'فَدُمُوعُ عَبْلَةَ أَصْبَحَتْ مُسْتَعْمَرَهْ',
      );
      final at = v.sadr.length + 1 + v.ajuz.indexOf('اصبحت');
      for (final cls in [TashkeelClass.fatha, TashkeelClass.kasra]) {
        final probs = [...v.probs];
        probs[at] = [
          for (final c in TashkeelClass.values) c == cls ? 1.0 : 0.0,
        ];
        final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, probs);
        final best = r.best!;
        expect(best.meter.name, 'الكامل');
        // The letter and its mark are the user's; it is read as a hamza.
        expect(baseOf(best.ajuz), v.ajuz);
        expect(best.ajuz, contains('ا${cls.marks}صْبَحَتْ'));
      }
    });
  });

  group('a final ya that may be an alif maqsura', () {
    const sadr = 'عَلَى قَدْرِ أَهْلِ الْعَزْمِ تَأْتِي الْعَزَائِمُ';
    const ajuz = 'وَتَأْتِي عَلَى قَدْرِ الْكِرَامِ الْمَكَارِمُ';

    test('is read sakin, and written ى after a fatha, where the meter asks '
        'for it', () {
      final v = typed(sadr, ajuz);
      expect(v.sadr, startsWith('علي قدر'));

      final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
      final best = r.best!;
      expect(best.meter.name, 'الطويل');
      expect(best.sadr, startsWith('عَلَى قَدْرِ'));
      expect(best.ajuz, contains('عَلَى قَدْرِ'));
      // A ya that is a long vowel stays a ya.
      expect(best.sadr, contains('تَاتِي'));

      final old = GuidedDiacritizer.analyze(
        v.sadr,
        v.ajuz,
        v.probs,
        settings: reference,
      );
      expect(old.best?.meter.name, isNot('الطويل'));
    });

    test('a mark the user typed on the ya is kept', () {
      final v = typed(sadr, ajuz);
      // The user typed عَلَيَّ, sure of it.
      final probs = [...v.probs];
      probs[2] = [
        for (final c in TashkeelClass.values)
          c == TashkeelClass.shaddaFatha ? 1.0 : 0.0,
      ];
      // With that ya the verse is far from any meter: whatever is found,
      // if anything, keeps it.
      final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, probs);
      expect(r.best?.meter.name, isNot('الطويل'));
      for (final m in r.meters) {
        expect(baseOf(m.sadr), startsWith('علي '));
        expect(
          TashkeelClass.split(m.sadr).classes[2],
          TashkeelClass.shaddaFatha,
        );
      }
    });

    test('a ya the probabilities read sakin stays a ya', () {
      // يَدَيْ: the dual, not an alif maqsura.
      final v = typed('بَيْنَ يَدَيْ', '');
      final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
      for (final m in r.meters) {
        expect(baseOf(m.sadr), v.sadr);
      }
      expect(standard.finalYaCost, isNotNull);
    });
  });
}
