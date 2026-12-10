import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/core/arabic_text.dart';

void main() {
  group('arabicDigits', () {
    test('writes each digit in its Arabic-Indic form', () {
      expect(arabicDigits('0123456789'), '٠١٢٣٤٥٦٧٨٩');
      expect(arabicDigits(8), '٨');
      expect(arabicDigits(11), '١١');
      expect(arabicDigits(2026), '٢٠٢٦');
    });

    test('leaves everything else as it is', () {
      expect(arabicDigits('٨ كلمات من 9'), '٨ كلمات من ٩');
      expect(arabicDigits('كلمتان'), 'كلمتان');
      expect(arabicDigits(''), '');
    });
  });

  group('ltrIsolate', () {
    test('wraps a run between a left-to-right isolate and its end', () {
      expect(ltrIsolate('//0/0'), '\u2066//0/0\u2069');
      expect(ltrIsolate('//0/0').runes.first, 0x2066);
      expect(ltrIsolate('//0/0').runes.last, 0x2069);
    });

    test('leaves the run itself as it is', () {
      const run = '///0//0';
      expect(ltrIsolate(run).substring(1, run.length + 1), run);
    });
  });
}
