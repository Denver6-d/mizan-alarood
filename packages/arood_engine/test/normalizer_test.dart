import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('rule 1: normalization', () {
    test('alif + combining hamza above becomes أ', () {
      expect(normalizeArabic('ا$hamzaAboveكل'), 'أكل');
    });

    test('alif + combining hamza below becomes إ', () {
      expect(normalizeArabic('ا$hamzaBelowلى'), 'إلى');
    });

    test('a haraka between the alif and the hamza does not block it', () {
      expect(normalizeArabic('اَ$hamzaAboveكَلَ'), 'أَكَلَ');
      expect(normalizeArabic('اِ$hamzaBelowلَى'), 'إِلَى');
    });

    test('NFC composes the other hamza seats and the madda', () {
      expect(normalizeArabic('سو$hamzaAboveال'), 'سؤال');
      expect(normalizeArabic('بي$hamzaAboveر'), 'بئر');
      expect(normalizeArabic('ا$maddahAboveمن'), 'آمن');
    });

    test('tatweel is removed', () {
      expect(normalizeArabic('كَ$tatweelتَ$tatweel$tatweelبَ'), 'كَتَبَ');
    });

    test('Quranic annotation marks are removed', () {
      final pauseMark = String.fromCharCode(0x06D6);
      final endOfAyah = String.fromCharCode(0x06DD);
      expect(normalizeArabic('قُلْ$pauseMark هُوَ $endOfAyah'), 'قُلْ هُوَ ');
    });

    test('the Quranic sukun shape becomes a plain sukun', () {
      final quranicSukun = String.fromCharCode(0x06E1);
      expect(normalizeArabic('قُل$quranicSukun'), 'قُلْ');
    });

    test('hamza letters are kept as they are', () {
      expect(normalizeArabic('أَ إِ ؤُ ئِ ءَ'), 'أَ إِ ؤُ ئِ ءَ');
    });

    test('alif wasla and dagger alif are kept', () {
      final text = '$alifWaslaلرَّحْمَ$daggerAlifنُ';
      final normalized = normalizeArabic(text);
      expect(normalized, contains(alifWasla));
      expect(normalized, contains(daggerAlif));
    });

    test('normalizing twice changes nothing more', () {
      final once = normalizeArabic('اَ$hamzaAboveللَّ$tatweelهُ');
      expect(normalizeArabic(once), once);
    });
  });
}
