import 'package:arood_engine/arood_engine.dart';

/// A classical verse with the feet it is scanned on.
///
/// The feet are written fully vowelled, exactly as each one is realised in
/// this verse (a foot that underwent a change is written in its changed
/// form). The expected symbols are read off these feet, never off the engine.
class Verse {
  const Verse({
    required this.meter,
    required this.poet,
    required this.sadr,
    required this.ajuz,
    required this.sadrFeet,
    required this.ajuzFeet,
    this.sadrText,
    this.sadrNotes = const [],
    this.ajuzNotes = const [],
  });

  final String meter;
  final String poet;
  final String sadr;
  final String ajuz;
  final List<String> sadrFeet;
  final List<String> ajuzFeet;

  /// The arudi writing expected for the first half, where it is pinned down.
  final String? sadrText;

  /// The notes each half is expected to raise.
  final List<AmbiguityRule> sadrNotes;
  final List<AmbiguityRule> ajuzNotes;
}

const List<Verse> verses = [
  Verse(
    meter: 'الطويل',
    poet: 'امرؤ القيس',
    sadr: 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ',
    ajuz: 'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ',
    sadrFeet: [
      'فَعُولُنْ',
      'مَفَاعِيلُنْ',
      'فَعُولُنْ',
      'مَفَاعِلُنْ',
    ], // VERIFY
    ajuzFeet: ['فَعُولُنْ', 'مَفَاعِيلُنْ', 'فَعُولُ', 'مَفَاعِلُنْ'], // VERIFY
  ),
  Verse(
    meter: 'البسيط',
    poet: 'المتنبي',
    sadr: 'الْخَيْلُ وَاللَّيْلُ وَالْبَيْدَاءُ تَعْرِفُنِي',
    ajuz: 'وَالسَّيْفُ وَالرُّمْحُ وَالْقِرْطَاسُ وَالْقَلَمُ',
    sadrFeet: [
      'مُسْتَفْعِلُنْ',
      'فَاعِلُنْ',
      'مُسْتَفْعِلُنْ',
      'فَعِلُنْ',
    ], // VERIFY
    ajuzFeet: [
      'مُسْتَفْعِلُنْ',
      'فَاعِلُنْ',
      'مُسْتَفْعِلُنْ',
      'فَعِلُنْ',
    ], // VERIFY
  ),
  Verse(
    meter: 'الكامل',
    poet: 'عنترة بن شداد',
    sadr: 'هَلْ غَادَرَ الشُّعَرَاءُ مِنْ مُتَرَدَّمِ',
    ajuz: 'أَمْ هَلْ عَرَفْتَ الدَّارَ بَعْدَ تَوَهُّمِ',
    sadrFeet: ['مُتْفَاعِلُنْ', 'مُتَفَاعِلُنْ', 'مُتَفَاعِلُنْ'], // VERIFY
    ajuzFeet: ['مُتْفَاعِلُنْ', 'مُتْفَاعِلُنْ', 'مُتَفَاعِلُنْ'], // VERIFY
  ),
  Verse(
    meter: 'الوافر',
    poet: 'عمرو بن كلثوم',
    sadr: 'أَلَا هُبِّي بِصَحْنِكِ فَاصْبَحِينَا',
    ajuz: 'وَلَا تُبْقِي خُمُورَ الْأَنْدَرِينَا',
    sadrFeet: ['مُفَاعَلْتُنْ', 'مُفَاعَلَتُنْ', 'فَعُولُنْ'], // VERIFY
    ajuzFeet: ['مُفَاعَلْتُنْ', 'مُفَاعَلْتُنْ', 'فَعُولُنْ'], // VERIFY
  ),
  Verse(
    meter: 'الخفيف',
    poet: 'أبو العلاء المعري',
    sadr: 'غَيْرُ مُجْدٍ فِي مِلَّتِي وَاعْتِقَادِي',
    ajuz: 'نَوْحُ بَاكٍ وَلَا تَرَنُّمُ شَادِ',
    sadrFeet: ['فَاعِلَاتُنْ', 'مُسْتَفْعِلُنْ', 'فَاعِلَاتُنْ'], // VERIFY
    ajuzFeet: ['فَاعِلَاتُنْ', 'مُتَفْعِلُنْ', 'فَعِلَاتُنْ'], // VERIFY
  ),
  Verse(
    meter: 'الرمل',
    poet: 'لبيد بن ربيعة',
    sadr: 'إِنَّ تَقْوَى رَبِّنَا خَيْرُ نَفَلْ',
    ajuz: 'وَبِإِذْنِ اللَّهِ رَيْثِي وَعَجَلْ',
    sadrFeet: ['فَاعِلَاتُنْ', 'فَاعِلَاتُنْ', 'فَعِلُنْ'], // VERIFY
    ajuzFeet: ['فَعِلَاتُنْ', 'فَاعِلَاتُنْ', 'فَعِلُنْ'], // VERIFY
  ),
  Verse(
    meter: 'الرجز',
    poet: 'شاهد عروضي',
    sadr: 'دَارٌ لِسَلْمَى إِذْ سُلَيْمَى جَارَةٌ',
    ajuz: 'قَفْرٌ تُرَى آيَاتُهَا مِثْلَ الزُّبُرْ',
    sadrFeet: ['مُسْتَفْعِلُنْ', 'مُسْتَفْعِلُنْ', 'مُسْتَفْعِلُنْ'], // VERIFY
    ajuzFeet: ['مُسْتَفْعِلُنْ', 'مُسْتَفْعِلُنْ', 'مُسْتَفْعِلُنْ'], // VERIFY
    // The tanween that ends the first half is pronounced: جَارَتُنْ.
    sadrText: 'دَارُنْ لِسَلْمَى إِذْ سُلَيْمَى جَارَتُنْ', // VERIFY
  ),
  Verse(
    meter: 'المتقارب',
    poet: 'بشر بن أبي خازم',
    sadr: 'فَأَمَّا تَمِيمٌ تَمِيمُ بْنُ مُرٍّ',
    ajuz: 'فَأَلْفَاهُمُ الْقَوْمُ رَوْبَى نِيَامَا',
    sadrFeet: ['فَعُولُنْ', 'فَعُولُنْ', 'فَعُولُنْ', 'فَعُولُنْ'], // VERIFY
    ajuzFeet: ['فَعُولُنْ', 'فَعُولُنْ', 'فَعُولُنْ', 'فَعُولُنْ'], // VERIFY
    // The tanween that ends the first half is pronounced: مُرْرِنْ.
    sadrText: 'فَأَمْمَا تَمِيمُنْ تَمِيمُ بْنُ مُرْرِنْ', // VERIFY
  ),
  Verse(
    meter: 'البسيط',
    poet: 'المتنبي',
    sadr: 'أَنَا الَّذِي نَظَرَ الْأَعْمَى إِلَى أَدَبِي',
    ajuz: 'وَأَسْمَعَتْ كَلِمَاتِي مَنْ بِهِ صَمَمُ',
    sadrFeet: [
      'مُتَفْعِلُنْ',
      'فَعِلُنْ',
      'مُسْتَفْعِلُنْ',
      'فَعِلُنْ',
    ], // VERIFY
    ajuzFeet: [
      'مُتَفْعِلُنْ',
      'فَعِلُنْ',
      'مُسْتَفْعِلُنْ',
      'فَعِلُنْ',
    ], // VERIFY
  ),
  Verse(
    meter: 'الطويل',
    poet: 'المتنبي',
    sadr: 'عَلَى قَدْرِ أَهْلِ الْعَزْمِ تَأْتِي الْعَزَائِمُ',
    ajuz: 'وَتَأْتِي عَلَى قَدْرِ الْكِرَامِ الْمَكَارِمُ',
    sadrFeet: [
      'فَعُولُنْ',
      'مَفَاعِيلُنْ',
      'فَعُولُنْ',
      'مَفَاعِلُنْ',
    ], // VERIFY
    ajuzFeet: [
      'فَعُولُنْ',
      'مَفَاعِيلُنْ',
      'فَعُولُنْ',
      'مَفَاعِلُنْ',
    ], // VERIFY
  ),
];

/// Reads the symbols straight off a fully vowelled foot: a letter carrying a
/// short vowel is "/", every other letter is "0".
///
/// This is deliberately independent of the engine.
String symbolsOfFoot(String foot) {
  final runes = foot.runes.toList();
  final buffer = StringBuffer();
  for (var i = 0; i < runes.length; i++) {
    if (_isMark(runes[i])) continue;
    final next = i + 1 < runes.length ? runes[i + 1] : 0;
    buffer.write(_isShortVowel(next) ? '/' : '0');
  }
  return buffer.toString();
}

String symbolsOfFeet(List<String> feet) => feet.map(symbolsOfFoot).join();

bool _isShortVowel(int rune) => rune >= 0x064E && rune <= 0x0650;

bool _isMark(int rune) => rune >= 0x064B && rune <= 0x0652;
