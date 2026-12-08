// مفاتيح البحور of صفي الدين الحلي: each is a verse in the meter it names, its
// first half the line and its second half the feet. The meter expected of
// each is the one the line is the mnemonic of, never what the engine says.
import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

class _Line {
  const _Line(this.meter, this.sadr, this.ajuz);

  final String meter;
  final String sadr;
  final String ajuz;
}

const _lines = [
  _Line(
    'الطويل',
    'طَوِيلٌ لَهُ دُونَ الْبُحُورِ فَضَائِلُ',
    'فَعُولُنْ مَفَاعِيلُ فَعُولُنْ مَفَاعِلُ',
  ),
  _Line(
    'المديد',
    'لِمَدِيدِ الشِّعْرِ عِنْدِي صِفَاتُ',
    'فَاعِلَاتُنْ فَاعِلُنْ فَاعِلَاتُ',
  ),
  _Line(
    'البسيط',
    'إِنَّ الْبَسِيطَ لَدَيْهِ يُبْسَطُ الْأَمَلُ',
    'مُسْتَفْعِلُنْ فَاعِلُنْ مُسْتَفْعِلُنْ فَعِلُ',
  ),
  _Line(
    'الوافر',
    'بُحُورُ الشِّعْرِ وَافِرُهَا جَمِيلُ',
    'مُفَاعَلَتُنْ مُفَاعَلَتُنْ فَعُولُ',
  ),
  _Line(
    'الكامل',
    'كَمُلَ الْجَمَالُ مِنَ الْبُحُورِ الْكَامِلُ',
    'مُتَفَاعِلُنْ مُتَفَاعِلُنْ مُتَفَاعِلُ',
  ),
  _Line('الهزج', 'عَلَى الْأَهْزَاجِ تَسْهِيلُ', 'مَفَاعِيلُنْ مَفَاعِيلُ'),
  _Line(
    'الرجز',
    'فِي أَبْحُرِ الْأَرْجَازِ بَحْرٌ يَسْهُلُ',
    'مُسْتَفْعِلُنْ مُسْتَفْعِلُنْ مُسْتَفْعِلُ',
  ),
  _Line(
    'الرمل',
    'رَمَلُ الْأَبْحُرِ تَرْوِيهِ الثِّقَاتُ',
    'فَاعِلَاتُنْ فَاعِلَاتُنْ فَاعِلَاتُ',
  ),
  _Line(
    'السريع',
    'بَحْرٌ سَرِيعٌ مَا لَهُ سَاحِلُ',
    'مُسْتَفْعِلُنْ مُسْتَفْعِلُنْ فَاعِلُ',
  ),
  _Line(
    'المنسرح',
    'مُنْسَرِحٌ فِيهِ يُضْرَبُ الْمَثَلُ',
    'مُسْتَفْعِلُنْ فَاعِلَاتُ مُفْتَعِلُ',
  ),
  _Line(
    'الخفيف',
    'يَا خَفِيفًا خَفَّتْ بِهِ الْحَرَكَاتُ',
    'فَاعِلَاتُنْ مُسْتَفْعِلُنْ فَاعِلَاتُ',
  ),
  _Line('المضارع', 'تُعَدُّ الْمُضَارِعَاتُ', 'مَفَاعِيلُ فَاعِلَاتُ'),
  _Line('المقتضب', 'اقْتَضِبْ كَمَا سَأَلُوا', 'فَاعِلَاتُ مُفْتَعِلُ'),
  _Line('المجتث', 'إِنْ جُثَّتِ الْحَرَكَاتُ', 'مُسْتَفْعِلُنْ فَاعِلَاتُ'),
  _Line(
    'المتقارب',
    'عَنِ الْمُتَقَارِبِ قَالَ الْخَلِيلُ',
    'فَعُولُنْ فَعُولُنْ فَعُولُنْ فَعُولُ',
  ),
  _Line(
    'المتدارك',
    'حَرَكَاتُ الْمُحْدَثِ تَنْتَقِلُ',
    'فَعِلُنْ فَعِلُنْ فَعِلُنْ فَعِلُ',
  ),
];

void main() {
  test('there is a line for each of the sixteen meters, in their order', () {
    expect(_lines.map((line) => line.meter), meters.map((meter) => meter.name));
  });

  group('each line is in the meter it names', () {
    for (final line in _lines) {
      test(line.meter, () {
        final analysis = analyzeVerse(line.sadr, line.ajuz);
        expect(
          analysis.fits,
          isTrue,
          reason:
              'fits no meter; nearest '
              '${analysis.breakReport?.meter.name} '
              '${analysis.breakReport?.form.name}',
        );
        expect(analysis.best!.meter.name, line.meter);
      });
    }
  });
}
