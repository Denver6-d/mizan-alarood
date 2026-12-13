/// The Arabic words the result screen says its findings in. Pure Dart.
library;

import 'package:arood_engine/arood_engine.dart' as engine;

import 'arabic_text.dart';

/// How a foot is described once it has undergone a change: مقبوض, مخبون ...
///
/// Each entry is the word for a ضرب (masculine) and for an عروض (feminine).
const Map<engine.Change, (String, String)> _changed = {
  engine.Change.khabn: ('مخبون', 'مخبونة'),
  engine.Change.tayy: ('مطويّ', 'مطويّة'),
  engine.Change.khabl: ('مخبول', 'مخبولة'),
  engine.Change.qabd: ('مقبوض', 'مقبوضة'),
  engine.Change.kaff: ('مكفوف', 'مكفوفة'),
  engine.Change.shakl: ('مشكول', 'مشكولة'),
  engine.Change.idmar: ('مضمر', 'مضمرة'),
  engine.Change.waqs: ('موقوص', 'موقوصة'),
  engine.Change.khazl: ('مخزول', 'مخزولة'),
  engine.Change.asb: ('معصوب', 'معصوبة'),
  engine.Change.aql: ('معقول', 'معقولة'),
  engine.Change.tashith: ('مشعَّث', 'مشعَّثة'),
  engine.Change.hadhf: ('محذوف', 'محذوفة'),
  engine.Change.qat: ('مقطوع', 'مقطوعة'),
  engine.Change.qasr: ('مقصور', 'مقصورة'),
  engine.Change.batr: ('أبتر', 'بتراء'),
  engine.Change.qatf: ('مقطوف', 'مقطوفة'),
  engine.Change.hadhadh: ('أحذّ', 'حذّاء'),
  engine.Change.salm: ('أصلم', 'صلماء'),
  engine.Change.kashf: ('مكشوف', 'مكشوفة'),
  engine.Change.waqf: ('موقوف', 'موقوفة'),
  engine.Change.tadhyil: ('مذيَّل', 'مذيَّلة'),
  engine.Change.tarfil: ('مرفَّل', 'مرفَّلة'),
  engine.Change.tasbigh: ('مسبَّغ', 'مسبَّغة'),
};

/// What an عروض ([feminine]) or a ضرب is called after [changes]: صحيح when
/// it has none, مقبوض, محذوف مخبون ...
String footState(List<engine.Change> changes, {required bool feminine}) {
  if (changes.isEmpty) return feminine ? 'صحيحة' : 'صحيح';
  return [
    for (final change in changes)
      feminine ? _changed[change]!.$2 : _changed[change]!.$1,
  ].join(' ');
}

/// The names of the letters, each with its article.
const Map<String, String> _letterNames = {
  'ء': 'الهمزة',
  'أ': 'الهمزة',
  'إ': 'الهمزة',
  'ؤ': 'الهمزة',
  'ئ': 'الهمزة',
  'آ': 'الهمزة',
  'ا': 'الألف',
  'ى': 'الألف',
  'ب': 'الباء',
  'ت': 'التاء',
  'ة': 'التاء',
  'ث': 'الثاء',
  'ج': 'الجيم',
  'ح': 'الحاء',
  'خ': 'الخاء',
  'د': 'الدال',
  'ذ': 'الذال',
  'ر': 'الراء',
  'ز': 'الزاي',
  'س': 'السين',
  'ش': 'الشين',
  'ص': 'الصاد',
  'ض': 'الضاد',
  'ط': 'الطاء',
  'ظ': 'الظاء',
  'ع': 'العين',
  'غ': 'الغين',
  'ف': 'الفاء',
  'ق': 'القاف',
  'ك': 'الكاف',
  'ل': 'اللام',
  'م': 'الميم',
  'ن': 'النون',
  'ه': 'الهاء',
  'و': 'الواو',
  'ي': 'الياء',
};

/// The name of [letter]: الميم، الهمزة ... The letter itself when it has
/// none.
String letterName(String letter) => _letterNames[letter] ?? letter;

/// [letter] by its name and its vowel: الميم المضمومة، اللام الساكنة.
String letterWithVowel(String letter, engine.Haraka? haraka) {
  final vowel = switch (haraka) {
    engine.Haraka.fatha => 'المفتوحة',
    engine.Haraka.damma => 'المضمومة',
    engine.Haraka.kasra => 'المكسورة',
    null => 'الساكنة',
  };
  return '${letterName(letter)} $vowel';
}

/// How many words of how many lack tashkeel, in a sentence, its numbers in
/// Arabic-Indic digits.
String missingTashkeelSentence(int missing, int total) {
  final count = arabicDigits(missing);
  final words = switch (missing) {
    1 => 'كلمة واحدة',
    2 => 'كلمتان',
    >= 3 && <= 10 => '$count كلمات',
    _ => '$count كلمة',
  };
  final verb = missing == 2 ? 'تحتاجان' : 'تحتاج';
  return '$words من ${arabicDigits(total)} $verb إلى تشكيل.';
}

/// What is wrong with a verse and where, in one plain sentence, from the
/// first place it leaves the meter it is nearest to.
String breakSentence(engine.MismatchKind kind, String word) {
  final what = switch (kind) {
    engine.MismatchKind.missingMoving => 'ينقصه حرف متحرك',
    engine.MismatchKind.missingSakin => 'ينقصه حرف ساكن',
    engine.MismatchKind.extraMoving => 'فيه حرف متحرك زائد',
    engine.MismatchKind.extraSakin => 'فيه ساكن زائد',
    engine.MismatchKind.sakinForMoving => 'فيه ساكن في موضع متحرك',
    engine.MismatchKind.movingForSakin => 'فيه متحرك في موضع ساكن',
  };
  return word.isEmpty ? '$what.' : '$what في «$word».';
}

/// How many words a repair changes, as the object of «عدّلت حركات»: كلمة
/// واحدة، كلمتين، ٣ كلمات.
String wordsToRepair(int count) => switch (count) {
  1 => 'كلمة واحدة',
  2 => 'كلمتين',
  >= 3 && <= 10 => '${arabicDigits(count)} كلمات',
  _ => '${arabicDigits(count)} كلمة',
};
