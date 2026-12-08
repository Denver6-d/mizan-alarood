/// Cutting a broken half into the feet of its nearest pattern. Pure Dart.
library;

/// Where each foot of a pattern falls in a verse that does not quite fit it.
///
/// [verse] is the run of "/" and "0" of the half and [feet] the symbols of
/// each foot of the pattern. The result has, for each foot, the range of
/// [verse] that stands for it: `start` to `end`, the end not included. The
/// ranges follow one another and cover the verse.
///
/// The cut follows a shortest way of turning the verse into the pattern
/// (adding, dropping or swapping one symbol at a time), and it keeps
/// everything the two have in common at the start: a slip is put as late as
/// it can be.
List<({int start, int end})> alignToFeet(String verse, List<String> feet) {
  final pattern = feet.join();
  final n = verse.length;
  final m = pattern.length;

  // rest[i][j]: the distance between what follows verse[i] and pattern[j].
  final rest = List.generate(n + 2, (_) => List<int>.filled(m + 2, 0));
  for (var i = n; i >= 0; i--) {
    for (var j = m; j >= 0; j--) {
      if (i == n) {
        rest[i][j] = m - j;
      } else if (j == m) {
        rest[i][j] = n - i;
      } else if (verse.codeUnitAt(i) == pattern.codeUnitAt(j)) {
        rest[i][j] = rest[i + 1][j + 1];
      } else {
        var least = rest[i + 1][j + 1];
        if (rest[i + 1][j] < least) least = rest[i + 1][j];
        if (rest[i][j + 1] < least) least = rest[i][j + 1];
        rest[i][j] = least + 1;
      }
    }
  }

  // The place in the pattern where each foot ends.
  final ends = <int>[];
  var total = 0;
  for (final foot in feet) {
    total += foot.length;
    ends.add(total);
  }

  final cuts = List<int>.filled(feet.length, n);
  var next = 0; // the first foot whose end has not been reached
  void reached(int i, int j) {
    while (next < feet.length - 1 && ends[next] <= j) {
      cuts[next] = i;
      next++;
    }
  }

  var i = 0;
  var j = 0;
  reached(i, j);
  while (i < n || j < m) {
    if (i < n && j < m && verse.codeUnitAt(i) == pattern.codeUnitAt(j)) {
      i++;
      j++;
    } else {
      const impossible = 1 << 30;
      final drop = i < n ? rest[i + 1][j] : impossible;
      final add = j < m ? rest[i][j + 1] : impossible;
      final swap = i < n && j < m ? rest[i + 1][j + 1] : impossible;
      var least = drop < add ? drop : add;
      if (swap < least) least = swap;
      // Of equally short ways, the one that brings the lengths together.
      final extra = (n - i) - (m - j);
      final bool doDrop;
      final bool doAdd;
      if (extra > 0) {
        doDrop = drop == least;
        doAdd = !doDrop && swap != least;
      } else if (extra < 0) {
        doAdd = add == least;
        doDrop = !doAdd && swap != least;
      } else {
        doDrop = swap != least && drop == least;
        doAdd = swap != least && !doDrop;
      }
      if (doDrop) {
        i++;
      } else if (doAdd) {
        j++;
      } else {
        i++;
        j++;
      }
    }
    reached(i, j);
  }

  var start = 0;
  return [
    for (var k = 0; k < feet.length; k++)
      (start: start, end: start = k == feet.length - 1 ? n : cuts[k]),
  ];
}
