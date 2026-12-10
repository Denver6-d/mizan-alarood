/// Where the words of a half stand in the text as it was typed. Pure Dart.
///
/// The engine names words by their index. To put a cursor in one of them the
/// app needs its place in the typed text, so the words are cut here the way
/// the engine cuts them: a word is a run of Arabic letters and their marks.
library;

/// Where each word of [text] starts and ends, the end not included, in
/// UTF-16 code units.
List<({int start, int end})> wordRanges(String text) {
  final ranges = <({int start, int end})>[];
  int? start;
  var end = 0;
  for (var i = 0; i < text.length; i++) {
    final unit = text.codeUnitAt(i);
    if (_isLetter(unit)) {
      start ??= i;
      end = i + 1;
    } else if (_isMark(unit)) {
      if (start != null) end = i + 1;
    } else if (!_isIgnored(unit)) {
      if (start != null) ranges.add((start: start, end: end));
      start = null;
    }
  }
  if (start != null) ranges.add((start: start, end: end));
  return ranges;
}

/// The place for a cursor in the word [index] of [text]: right after its
/// first letter and the marks on it, so that the next mark typed lands on
/// that letter. Null when the text has no such word.
int? cursorInWord(String text, int index) {
  final ranges = wordRanges(text);
  if (index < 0 || index >= ranges.length) return null;
  final range = ranges[index];
  var cursor = range.start + 1;
  while (cursor < range.end && _isMark(text.codeUnitAt(cursor))) {
    cursor++;
  }
  return cursor;
}

bool _isLetter(int unit) =>
    (unit >= 0x0621 && unit <= 0x063A) ||
    (unit >= 0x0641 && unit <= 0x064A) ||
    unit == 0x0671;

bool _isMark(int unit) => (unit >= 0x064B && unit <= 0x0655) || unit == 0x0670;

/// What the engine drops before it cuts the words: the tatweel, invisible
/// formatting characters and the Quranic annotation signs.
bool _isIgnored(int unit) =>
    unit == 0x0640 ||
    unit == 0x061C ||
    (unit >= 0x200B && unit <= 0x200F) ||
    (unit >= 0x202A && unit <= 0x202E) ||
    (unit >= 0x2066 && unit <= 0x2069) ||
    unit == 0xFEFF ||
    (unit >= 0x0610 && unit <= 0x061A) ||
    (unit >= 0x06D6 && unit <= 0x06ED) ||
    (unit >= 0x08D3 && unit <= 0x08FF);
