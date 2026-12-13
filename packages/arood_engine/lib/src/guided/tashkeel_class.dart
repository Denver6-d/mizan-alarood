import 'package:unorm_dart/unorm_dart.dart' as unorm;

import '../chars.dart' as ch;

/// What the meter can tell apart about the mark of a letter: whether the
/// letter is sakin or moving, carries a tanween, or is doubled.
enum TashkeelGroup {
  /// No mark, or a sukun.
  sakin,

  /// A fatha, a damma or a kasra.
  moving,

  /// A tanween.
  tanween,

  /// A shadda with no vowel.
  shadda,

  /// A shadda with a fatha, a damma or a kasra.
  shaddaMoving,

  /// A shadda with a tanween.
  shaddaTanween,
}

/// The fifteen marks a letter can carry, as a diacritizer predicts them.
///
/// The order is fixed: a row of probabilities given to [GuidedDiacritizer]
/// has one value per class, in this order. A shadda is written before the
/// vowel that goes with it.
enum TashkeelClass {
  none(''),
  fatha(ch.fatha),
  damma(ch.damma),
  kasra(ch.kasra),
  sukun(ch.sukun),
  fathatan(ch.fathatan),
  dammatan(ch.dammatan),
  kasratan(ch.kasratan),
  shadda(ch.shadda),
  shaddaFatha('${ch.shadda}${ch.fatha}'),
  shaddaDamma('${ch.shadda}${ch.damma}'),
  shaddaKasra('${ch.shadda}${ch.kasra}'),
  shaddaFathatan('${ch.shadda}${ch.fathatan}'),
  shaddaDammatan('${ch.shadda}${ch.dammatan}'),
  shaddaKasratan('${ch.shadda}${ch.kasratan}');

  const TashkeelClass(this.marks);

  /// The marks written after the letter.
  final String marks;

  TashkeelGroup get group => switch (this) {
    none || sukun => TashkeelGroup.sakin,
    fatha || damma || kasra => TashkeelGroup.moving,
    fathatan || dammatan || kasratan => TashkeelGroup.tanween,
    shadda => TashkeelGroup.shadda,
    shaddaFatha || shaddaDamma || shaddaKasra => TashkeelGroup.shaddaMoving,
    shaddaFathatan ||
    shaddaDammatan ||
    shaddaKasratan => TashkeelGroup.shaddaTanween,
  };

  /// The class of the marks written on one letter, in any order. A shadda
  /// with a sukun is a shadda; a second vowel is ignored, and so is anything
  /// that is not a haraka, a tanween, a sukun or a shadda.
  static TashkeelClass ofMarks(String marks) {
    var hasShadda = false;
    String? vowel;
    for (final unit in marks.codeUnits) {
      if (!_isMark(unit)) continue;
      final mark = String.fromCharCode(unit);
      if (mark == ch.shadda) {
        hasShadda = true;
      } else {
        vowel ??= mark;
      }
    }
    if (hasShadda && vowel == ch.sukun) vowel = null;
    final written = '${hasShadda ? ch.shadda : ''}${vowel ?? ''}';
    return values.firstWhere((c) => c.marks == written);
  }

  /// [text] without its marks, and the class of each of its characters.
  ///
  /// The text is put in NFC first. Every haraka, tanween, sukun and shadda
  /// goes to the character before it; a dagger alif and a tatweel are left
  /// out. A character that carries nothing is [none]. This is the text a
  /// diacritizer is given, one class per character of [base].
  static ({String base, List<TashkeelClass> classes}) split(String text) {
    final base = StringBuffer();
    final marks = <StringBuffer>[];
    for (final unit in unorm.nfc(text).codeUnits) {
      if (unit == 0x0670 || unit == 0x0640) continue;
      if (_isMark(unit)) {
        if (marks.isNotEmpty) marks.last.writeCharCode(unit);
        continue;
      }
      base.writeCharCode(unit);
      marks.add(StringBuffer());
    }
    return (
      base: base.toString(),
      classes: [for (final m in marks) ofMarks(m.toString())],
    );
  }

  /// A haraka, a tanween, a sukun or a shadda.
  static bool _isMark(int unit) => unit >= 0x064B && unit <= 0x0652;
}
