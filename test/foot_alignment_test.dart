import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/features/analyzer/result/foot_alignment.dart';

/// The pieces of [verse] that stand for each foot.
List<String> cut(String verse, List<String> feet) => [
  for (final range in alignToFeet(verse, feet))
    verse.substring(range.start, range.end),
];

void main() {
  const tawil = ['//0/0', '//0/0/0', '//0/0', '//0//0'];

  test('a half that fits is cut at its feet', () {
    expect(cut(tawil.join(), tawil), tawil);
  });

  test('the ranges follow one another and cover the verse', () {
    for (final verse in ['//0/0//0/0/0///0//0//0', '/0', '', '////////']) {
      final ranges = alignToFeet(verse, tawil);
      expect(ranges, hasLength(tawil.length));
      expect(ranges.first.start, 0);
      expect(ranges.last.end, verse.length);
      for (var i = 1; i < ranges.length; i++) {
        expect(ranges[i].start, ranges[i - 1].end);
      }
    }
  });

  test('a missing sakin stays in the foot it is missing from', () {
    // The third foot has lost its first sakin: ///0 for //0/0.
    expect(cut('//0/0//0/0/0///0//0//0', tawil), [
      '//0/0',
      '//0/0/0',
      '///0',
      '//0//0',
    ]);
  });

  test('a letter too many stays in the foot it was added to', () {
    // وَبِصَحْنِكِ فَاصْ: ///0///0 where الوافر has //0///0.
    expect(cut('//0/0/0///0///0//0/0', ['//0/0/0', '//0///0', '//0/0']), [
      '//0/0/0',
      '///0///0',
      '//0/0',
    ]);
  });

  test('a moving letter missing at the start of a foot', () {
    // /0/0/0 where البسيط has /0/0//0: the first foot is short.
    expect(
      cut('/0/0/0/0//0/0/0//0///0', ['/0/0//0', '/0//0', '/0/0//0', '///0']),
      ['/0/0/0', '/0//0', '/0/0//0', '///0'],
    );
  });

  test('a sakin where a moving letter is due', () {
    expect(cut('//0/0//0/0/0//0/0//0/00', tawil), [
      '//0/0',
      '//0/0/0',
      '//0/0',
      '//0/00',
    ]);
  });

  test('no feet, no ranges', () {
    expect(alignToFeet('//0', const []), isEmpty);
  });

  test('one foot takes the whole verse', () {
    expect(cut('//0/0/', ['//0/0']), ['//0/0/']);
  });
}
