/// Putting diacritics on the letter before the cursor. Pure Dart: no Flutter
/// types, so the rules can be tested on plain strings.
library;

/// A mark of the tashkeel toolbar.
enum TashkeelMark {
  fatha(0x064E, 'فتحة'),
  damma(0x064F, 'ضمة'),
  kasra(0x0650, 'كسرة'),
  sukun(0x0652, 'سكون'),
  shadda(0x0651, 'شدة'),
  fathatan(0x064B, 'تنوين فتح'),
  dammatan(0x064C, 'تنوين ضم'),
  kasratan(0x064D, 'تنوين كسر');

  const TashkeelMark(this.codeUnit, this.label);

  /// The code unit of the combining mark.
  final int codeUnit;

  /// The Arabic name of the mark, read out by screen readers.
  final String label;

  /// The mark as a string.
  String get char => String.fromCharCode(codeUnit);

  /// The mark on a tatweel, so that it can be shown on its own.
  String get sample => 'ـ$char';
}

/// A text and where its cursor stands.
class TashkeelEdit {
  const TashkeelEdit(this.text, this.cursor);

  final String text;

  /// Offset of the cursor, in UTF-16 code units.
  final int cursor;

  @override
  bool operator ==(Object other) =>
      other is TashkeelEdit && other.text == text && other.cursor == cursor;

  @override
  int get hashCode => Object.hash(text, cursor);

  @override
  String toString() => 'TashkeelEdit("$text", $cursor)';
}

/// The rules of the tashkeel toolbar.
abstract final class TashkeelEditor {
  static const int _shadda = 0x0651;
  static const int _sukun = 0x0652;

  /// Puts [mark] on the letter before [cursor] in [text].
  ///
  /// * The mark goes right after its letter, wherever the cursor stands among
  ///   the marks that letter already has.
  /// * A letter carries one haraka: a fatha, damma, kasra, sukun or tanween
  ///   replaces the one already there.
  /// * A shadda lives beside the haraka, and is always written before it.
  /// * With no Arabic letter before the cursor nothing changes.
  ///
  /// The cursor ends after the marks of the letter.
  static TashkeelEdit apply(String text, int cursor, TashkeelMark mark) {
    final unchanged = TashkeelEdit(text, cursor);
    if (cursor < 0 || cursor > text.length) return unchanged;

    // The marks around the cursor all belong to one letter.
    var start = cursor;
    while (start > 0 && _isMark(text.codeUnitAt(start - 1))) {
      start--;
    }
    if (start == 0 || !_isLetter(text.codeUnitAt(start - 1))) return unchanged;
    var end = cursor;
    while (end < text.length && _isMark(text.codeUnitAt(end))) {
      end++;
    }

    var hasShadda = mark == TashkeelMark.shadda;
    int? haraka = mark == TashkeelMark.shadda ? null : mark.codeUnit;
    final others = StringBuffer();
    for (final unit in text.substring(start, end).codeUnits) {
      if (unit == _shadda) {
        hasShadda = true;
      } else if (_isHaraka(unit)) {
        if (mark == TashkeelMark.shadda) haraka = unit;
      } else {
        // A dagger alif and the like stay where they were, after the rest.
        others.writeCharCode(unit);
      }
    }

    final marks = StringBuffer();
    if (hasShadda) marks.writeCharCode(_shadda);
    if (haraka != null) marks.writeCharCode(haraka);
    marks.write(others);

    return TashkeelEdit(
      text.replaceRange(start, end, marks.toString()),
      start + marks.length,
    );
  }

  /// The marks the letter before [cursor] carries in [text]: the ones a
  /// toolbar shows as on. Empty when no Arabic letter stands there.
  static Set<TashkeelMark> marksAt(String text, int cursor) {
    if (cursor < 0 || cursor > text.length) return const {};
    var start = cursor;
    while (start > 0 && _isMark(text.codeUnitAt(start - 1))) {
      start--;
    }
    if (start == 0 || !_isLetter(text.codeUnitAt(start - 1))) return const {};
    var end = cursor;
    while (end < text.length && _isMark(text.codeUnitAt(end))) {
      end++;
    }
    final units = text.substring(start, end).codeUnits;
    return {
      for (final mark in TashkeelMark.values)
        if (units.contains(mark.codeUnit)) mark,
    };
  }

  /// A letter that can carry a mark.
  static bool _isLetter(int unit) =>
      (unit >= 0x0621 && unit <= 0x063A) ||
      (unit >= 0x0641 && unit <= 0x064A) ||
      unit == 0x0671;

  /// Fatha, damma, kasra, sukun or a tanween: a letter has one at most.
  static bool _isHaraka(int unit) =>
      (unit >= 0x064B && unit <= 0x0650) || unit == _sukun;

  /// Any combining mark of Arabic writing.
  static bool _isMark(int unit) =>
      (unit >= 0x064B && unit <= 0x0655) || unit == 0x0670;
}
