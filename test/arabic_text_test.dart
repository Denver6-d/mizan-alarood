import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/core/arabic_text.dart';

void main() {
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
