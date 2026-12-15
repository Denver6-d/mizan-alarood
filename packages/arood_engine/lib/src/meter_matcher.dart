import 'dart:typed_data';

import 'meters/foot.dart';
import 'meters/frequency.dart';
import 'meters/meter.dart';
import 'meters/pattern_index.dart';
import 'model.dart';

/// A foot found in a half.
class ScannedFoot {
  const ScannedFoot({
    required this.foot,
    required this.variant,
    required this.start,
    required this.end,
  });

  /// The base foot.
  final Foot foot;

  /// The shape the foot takes here.
  final FootVariant variant;

  /// Index of the first symbol of the foot. In a candidate this is an index
  /// into the units of the reading it was matched on.
  final int start;

  /// Index after the last symbol of the foot.
  final int end;

  /// The Arabic name of the shape.
  String get name => variant.name;

  String get symbols => variant.symbols;

  /// The Arabic names of the changes; empty when the foot is unchanged.
  List<String> get changeNames => variant.changeNames;

  @override
  String toString() => variant.toString();
}

/// One way two strings of symbols fit a form of a meter.
class MeterMatch {
  MeterMatch._(HalfPattern sadr, HalfPattern? ajuz, {required this.isMusarra})
    : meter = sadr.meter,
      form = sadr.form,
      formIndex = sadr.formIndex,
      sadrFeet = _scan(sadr),
      ajuzFeet = ajuz == null ? const [] : _scan(ajuz),
      arudNumber = sadr.role == PatternRole.single ? 0 : sadr.group + 1,
      darbNumber = (ajuz ?? sadr).entry + 1,
      cost = sadr.cost + (ajuz?.cost ?? 0),
      _key = '${sadr.formId}/${sadr.feetKey}/${ajuz?.feetKey}/$isMusarra';

  final Meter meter;
  final MeterForm form;

  /// The position of [form] among the forms of [meter].
  final int formIndex;

  /// True when the first half ends, not in its عروض, but in the shape of the
  /// ضرب the second half ends in (تصريع).
  final bool isMusarra;

  /// The feet of the first half, or of the one line of a single-line form.
  final List<ScannedFoot> sadrFeet;

  /// The feet of the second half; empty for a single-line form.
  final List<ScannedFoot> ajuzFeet;

  /// Which عروض of the form this is, counting from 1 in table order; 0 for
  /// a single-line form, where the line has no عروض apart from its ضرب.
  final int arudNumber;

  /// Which ضرب of that عروض this is, counting from 1 in table order.
  final int darbNumber;

  /// The sum of the ranking costs of all feet.
  final int cost;

  final String _key;

  bool get isSingleLine => ajuzFeet.isEmpty;

  /// The last foot of the first half.
  ScannedFoot get arud => sadrFeet.last;

  /// The last foot of the verse.
  ScannedFoot get darb => isSingleLine ? sadrFeet.last : ajuzFeet.last;

  /// Orders matches by cost, then by the rank of the meter, then by the
  /// order of the tables.
  static int compare(MeterMatch a, MeterMatch b) {
    var order = a.cost.compareTo(b.cost);
    if (order != 0) return order;
    order = a.meter.rank.compareTo(b.meter.rank);
    if (order != 0) return order;
    order = a.formIndex.compareTo(b.formIndex);
    if (order != 0) return order;
    if (a.isMusarra != b.isMusarra) return a.isMusarra ? 1 : -1;
    order = a.arudNumber.compareTo(b.arudNumber);
    if (order != 0) return order;
    return a.darbNumber.compareTo(b.darbNumber);
  }

  static List<ScannedFoot> _scan(HalfPattern pattern) {
    final feet = <ScannedFoot>[];
    var at = 0;
    for (final foot in pattern.feet) {
      final end = at + foot.variant.symbols.length;
      feet.add(
        ScannedFoot(
          foot: foot.foot,
          variant: foot.variant,
          start: at,
          end: end,
        ),
      );
      at = end;
    }
    return List.unmodifiable(feet);
  }
}

/// Every way [sadr] and [ajuz], two strings of "/" and "0", fit a meter,
/// cheapest first.
///
/// With an empty [ajuz] only the single-line forms (مشطور، منهوك) are
/// tried, and with a non-empty one only the forms that have two halves.
///
/// The first half must end in an عروض of the form and the second in a ضرب
/// paired with it. Failing that, a first half that ends in the very ضرب the
/// second half ends in is accepted as تصريع.
List<MeterMatch> matchSymbols(String sadr, [String ajuz = '']) {
  final index = PatternIndex.instance;
  final matches = <MeterMatch>[];
  const none = <HalfPattern>[];

  if (ajuz.isEmpty) {
    for (final line in index.single[sadr] ?? none) {
      matches.add(MeterMatch._(line, null, isMusarra: false));
    }
  } else {
    final second = index.darb[ajuz] ?? none;
    if (second.isEmpty) return matches;

    final regular = <int>{};
    for (final first in index.arud[sadr] ?? none) {
      for (final last in second) {
        if (first.formId == last.formId && first.group == last.group) {
          matches.add(MeterMatch._(first, last, isMusarra: false));
          regular.add(first.formId);
        }
      }
    }
    for (final first in index.darb[sadr] ?? none) {
      if (regular.contains(first.formId)) continue;
      for (final last in second) {
        if (first.formId == last.formId &&
            first.group == last.group &&
            first.entry == last.entry) {
          matches.add(MeterMatch._(first, last, isMusarra: true));
        }
      }
    }
  }

  // The same feet can be reached through two عروض groups: keep the first.
  final seen = <String>{};
  matches.retainWhere((match) => seen.add(match._key));
  matches.sort(MeterMatch.compare);
  return matches;
}

/// What a half typed on its own can be.
enum HalfRole {
  /// The whole line of a single-line form (مشطور، منهوك).
  line,

  /// The first half of a verse: حشو + عروض.
  sadr,

  /// The second half of a verse: حشو + ضرب.
  ajuz,
}

/// One way a half typed on its own fits a form of a meter: as the one line
/// of a single-line form, or as one half of a form of two.
class HalfMatch {
  HalfMatch._(HalfPattern pattern, this.role)
    : meter = pattern.meter,
      form = pattern.form,
      formIndex = pattern.formIndex,
      feet = MeterMatch._scan(pattern),
      arudNumber = pattern.role == PatternRole.single ? 0 : pattern.group + 1,
      darbNumber = pattern.entry + 1,
      cost = pattern.cost,
      _key = '${pattern.formId}/${pattern.feetKey}/${role.name}';

  final Meter meter;
  final MeterForm form;

  /// The position of [form] among the forms of [meter].
  final int formIndex;

  final HalfRole role;

  /// The feet of the half.
  final List<ScannedFoot> feet;

  /// Which عروض of the form, counting from 1 in table order; 0 for a
  /// single line.
  final int arudNumber;

  /// Which ضرب of that عروض, counting from 1; 0 for a first half, which
  /// ends in its عروض.
  final int darbNumber;

  /// The sum of the ranking costs of the feet.
  final int cost;

  final String _key;

  /// The last foot: the عروض of a first half, the ضرب of a second half or
  /// of a single line.
  ScannedFoot get last => feet.last;

  /// Orders matches by cost, then by the rank of the meter, the order of
  /// the forms, a first half before a second, and the order of the tables.
  static int compare(HalfMatch a, HalfMatch b) {
    var order = a.cost.compareTo(b.cost);
    if (order != 0) return order;
    order = a.meter.rank.compareTo(b.meter.rank);
    if (order != 0) return order;
    order = a.formIndex.compareTo(b.formIndex);
    if (order != 0) return order;
    order = a.role.index.compareTo(b.role.index);
    if (order != 0) return order;
    order = a.arudNumber.compareTo(b.arudNumber);
    if (order != 0) return order;
    return a.darbNumber.compareTo(b.darbNumber);
  }

  @override
  String toString() =>
      '${meter.name} ${form.name} ${role.name} (cost $cost): ${feet.join(' ')}';
}

/// Every way [symbols], one half on its own, fits a meter in one of
/// [roles], cheapest first: as the line of a single-line form, as a first
/// half (it ends in an عروض) or as a second half (it ends in a ضرب).
List<HalfMatch> matchHalf(
  String symbols, {
  Set<HalfRole> roles = const {HalfRole.line, HalfRole.sadr, HalfRole.ajuz},
}) {
  final index = PatternIndex.instance;
  const none = <HalfPattern>[];
  final matches = <HalfMatch>[
    if (roles.contains(HalfRole.line))
      for (final p in index.single[symbols] ?? none)
        HalfMatch._(p, HalfRole.line),
    if (roles.contains(HalfRole.sadr))
      for (final p in index.arud[symbols] ?? none)
        HalfMatch._(p, HalfRole.sadr),
    if (roles.contains(HalfRole.ajuz))
      for (final p in index.darb[symbols] ?? none)
        HalfMatch._(p, HalfRole.ajuz),
  ];
  // The same feet can be reached through two عروض groups: keep the first.
  final seen = <String>{};
  matches.retainWhere((match) => seen.add(match._key));
  matches.sort(HalfMatch.compare);
  return matches;
}

/// The number of patterns built for [meter], or for all meters.
int patternCount([Meter? meter]) => meter == null
    ? PatternIndex.instance.totalPatternCount
    : PatternIndex.instance.patternCount(meter);

/// How a half departs from the pattern closest to it.
enum MismatchKind {
  extraMoving('متحرك زائد'),
  extraSakin('ساكن زائد'),
  missingMoving('متحرك ناقص'),
  missingSakin('ساكن ناقص'),
  sakinForMoving('ساكن في موضع متحرك'),
  movingForSakin('متحرك في موضع ساكن');

  const MismatchKind(this.label);

  /// The Arabic description.
  final String label;
}

/// The first place where a half leaves its closest pattern.
class Mismatch {
  const Mismatch({
    required this.unitIndex,
    required this.sourceWordIndex,
    required this.kind,
  });

  /// Index into the units of the default reading of the half. It equals the
  /// number of units when a letter is missing after the last one.
  final int unitIndex;

  /// The source word of that unit (of the last unit when [unitIndex] is past
  /// the end).
  final int sourceWordIndex;

  final MismatchKind kind;

  @override
  String toString() => '${kind.name} at unit $unitIndex, word $sourceWordIndex';
}

/// One half of a verse that fits no meter, set against the closest pattern
/// of the meter it is nearest to.
class HalfBreak {
  const HalfBreak({
    required this.reading,
    required this.readingIndex,
    required this.closestSymbols,
    required this.closestFeet,
    required this.distance,
    required this.mismatch,
  });

  /// The reading that was compared: the one that fits when the half is
  /// sound, the default reading when it is broken.
  final AroodReading reading;

  /// The position of [reading] among the readings of the half.
  final int readingIndex;

  /// The symbols of the closest pattern.
  final String closestSymbols;

  /// The feet of the closest pattern; their ranges index [closestSymbols].
  final List<ScannedFoot> closestFeet;

  /// The number of symbols to add, drop or swap to reach the pattern; 0 when
  /// the half is sound.
  final int distance;

  /// Null when the half is sound.
  final Mismatch? mismatch;

  bool get isBroken => distance > 0;
}

/// Where a verse that fits no meter breaks.
class MeterBreak {
  const MeterBreak({
    required this.meter,
    required this.form,
    required this.isMusarra,
    required this.distance,
    required this.sadr,
    required this.ajuz,
    this.isFar = false,
    this.role,
    this.tied = const [],
    Meter? plainest,
  }) : plainest = plainest ?? meter;

  /// The meter the verse is nearest to.
  final Meter meter;
  final MeterForm form;

  /// The first half was set against the ضرب of the second (تصريع).
  final bool isMusarra;

  /// The sum of the distances of both halves.
  final int distance;

  /// The most symbols to add, drop or swap, over both halves, for a verse
  /// to be called near a meter whatever its halves.
  static const int nearDistance = 3;

  /// A verse is near a meter as well when one meter has each of its halves
  /// within this many symbols: a slip in each half is still a verse of
  /// that meter.
  static const int nearHalfDistance = 2;

  /// Whether the verse is near no meter at all: none has it within
  /// [nearDistance] symbols, nor each of its halves within
  /// [nearHalfDistance]. It is then not a verse of [meter] with a fault in
  /// it, and [meter] is only the least far.
  final bool isFar;

  final HalfBreak sadr;

  /// Null for a single line.
  final HalfBreak? ajuz;

  /// For a half typed on its own (see [locateHalfBreak]): what it was set
  /// against, a line, a first half or a second half. Null for a verse.
  final HalfRole? role;

  /// For a half typed on its own: the other meters with a pattern as near
  /// as [meter]'s, the more common first (see [compareByFrequency]), as
  /// [meter] is the most common of them all. A lone half is short, and a
  /// slip in it often brings it as near to several meters. Empty for a
  /// verse.
  final List<Meter> tied;

  /// Of [meter] and [tied], the one whose nearest pattern has the fewest
  /// changes of its feet (the least ranking cost; the rank of the meter
  /// settles the rest). The repair of the marks looks in it first: a mark
  /// wrong leaves the feet of the meter plain more often than it leaves
  /// the half in the most common meter. [meter] itself for a verse.
  final Meter plainest;
}

/// Finds the form nearest to a verse that fits none.
///
/// [sadrReadings] and [ajuzReadings] are the readings of the halves, default
/// first. Pass no [ajuzReadings] for a single line.
///
/// A half costs 0 when any of its readings fits, and otherwise the edit
/// distance from its default reading to the nearest pattern. Forms are
/// ordered by total distance, then by the ranking cost of the patterns
/// chosen, then by the rank of the meter.
MeterBreak? locateBreak({
  required List<AroodReading> sadrReadings,
  List<AroodReading> ajuzReadings = const [],
}) {
  if (sadrReadings.isEmpty) return null;
  final singleLine = ajuzReadings.isEmpty;
  final first = _Probe(sadrReadings);
  final second = singleLine ? null : _Probe(ajuzReadings);

  _Choice? best;
  // Whether some meter has each half within reach.
  var nearInHalves = false;
  void consider(FormPatterns form, _Fit? s, _Fit? a, {required bool musarra}) {
    if (s == null || (second != null && a == null)) return;
    final choice = _Choice(form, s, a, musarra);
    if (best == null || choice.compareTo(best!) < 0) best = choice;
    if (s.distance <= MeterBreak.nearHalfDistance &&
        (a == null || a.distance <= MeterBreak.nearHalfDistance)) {
      nearInHalves = true;
    }
  }

  for (final form in PatternIndex.instance.forms) {
    if (form.form.isSingleLine != singleLine) continue;
    if (second == null) {
      final line = first.closest(form.singleByEntry.expand((e) => e));
      consider(form, line, null, musarra: false);
      continue;
    }
    for (var g = 0; g < form.arudByGroup.length; g++) {
      final entries = form.darbByGroup[g];
      consider(
        form,
        first.closest(form.arudByGroup[g]),
        second.closest(entries.expand((e) => e)),
        musarra: false,
      );
      for (final entry in entries) {
        consider(
          form,
          first.closest(entry),
          second.closest(entry),
          musarra: true,
        );
      }
    }
  }

  final chosen = best;
  if (chosen == null) return null;
  return MeterBreak(
    meter: chosen.form.meter,
    form: chosen.form.form,
    isMusarra: chosen.musarra,
    distance: chosen.distance,
    isFar: chosen.distance > MeterBreak.nearDistance && !nearInHalves,
    sadr: first.report(chosen.sadr),
    ajuz: chosen.ajuz == null ? null : second!.report(chosen.ajuz!),
  );
}

/// Finds the pattern nearest to a half typed on its own that fits none:
/// the line of a single-line form, a first half or a second half.
///
/// [asSadr] and [asAjuz] are the readings of the half written as a first
/// half and as a second half (they differ only in a tanween at the end),
/// default first. A first-half pattern is set against [asSadr], the others
/// against [asAjuz]. The meters are ordered by the distance of their
/// nearest pattern, and those as near by how common each is, the more
/// common first; within a meter the nearest pattern is the one of least
/// distance, then of least ranking cost, the first form and the first role
/// (a line first).
///
/// The half is near a meter when its distance is at most
/// [MeterBreak.nearHalfDistance], the limit each half of a verse is held
/// to. (The limit of a whole verse, [MeterBreak.nearDistance], would call
/// half the short prose of the calibration near a meter: a half is short,
/// and the patterns of all the halves of all the forms are many.)
MeterBreak? locateHalfBreak({
  required List<AroodReading> asSadr,
  required List<AroodReading> asAjuz,
}) {
  if (asSadr.isEmpty || asAjuz.isEmpty) return null;
  final first = _Probe(asSadr);
  final second = _Probe(asAjuz);

  // The nearest pattern of each meter.
  final nearest =
      <Meter, ({FormPatterns form, _Fit fit, HalfRole role, _Probe probe})>{};
  void consider(FormPatterns form, _Fit? fit, HalfRole role, _Probe probe) {
    if (fit == null) return;
    final b = nearest[form.meter];
    if (b != null) {
      var order = fit.distance.compareTo(b.fit.distance);
      if (order == 0) order = fit.pattern.cost.compareTo(b.fit.pattern.cost);
      if (order == 0) order = form.formIndex.compareTo(b.form.formIndex);
      if (order == 0) order = role.index.compareTo(b.role.index);
      if (order >= 0) return;
    }
    nearest[form.meter] = (form: form, fit: fit, role: role, probe: probe);
  }

  for (final form in PatternIndex.instance.forms) {
    if (form.form.isSingleLine) {
      consider(
        form,
        second.closest(form.singleByEntry.expand((e) => e)),
        HalfRole.line,
        second,
      );
      continue;
    }
    consider(
      form,
      first.closest(form.arudByGroup.expand((e) => e)),
      HalfRole.sadr,
      first,
    );
    consider(
      form,
      second.closest(form.darbByGroup.expand((g) => g.expand((e) => e))),
      HalfRole.ajuz,
      second,
    );
  }

  if (nearest.isEmpty) return null;
  // By distance; of the meters as near, the more common first: a half of
  // الطويل with a slip is rarely a half of الرجز, however plain its feet.
  final ranked = nearest.values.toList()
    ..sort((a, b) {
      final order = a.fit.distance.compareTo(b.fit.distance);
      return order != 0
          ? order
          : compareByFrequency(a.form.meter, b.form.meter);
    });
  final chosen = ranked.first;
  final plainest = ranked
      .takeWhile((other) => other.fit.distance == chosen.fit.distance)
      .reduce((a, b) {
        var order = a.fit.pattern.cost.compareTo(b.fit.pattern.cost);
        if (order == 0) order = a.form.meter.rank.compareTo(b.form.meter.rank);
        return order <= 0 ? a : b;
      });
  return MeterBreak(
    meter: chosen.form.meter,
    form: chosen.form.form,
    isMusarra: false,
    distance: chosen.fit.distance,
    isFar: chosen.fit.distance > MeterBreak.nearHalfDistance,
    sadr: chosen.probe.report(chosen.fit),
    ajuz: null,
    role: chosen.role,
    tied: [
      for (final other in ranked.skip(1))
        if (other.fit.distance == chosen.fit.distance) other.form.meter,
    ],
    plainest: plainest.form.meter,
  );
}

/// A pattern set against a half.
class _Fit {
  const _Fit(this.pattern, this.distance, this.readingIndex);

  final HalfPattern pattern;
  final int distance;
  final int readingIndex;
}

/// A form with the pattern chosen for each half.
class _Choice implements Comparable<_Choice> {
  _Choice(this.form, this.sadr, this.ajuz, this.musarra)
    : distance = sadr.distance + (ajuz?.distance ?? 0),
      cost = sadr.pattern.cost + (ajuz?.pattern.cost ?? 0);

  final FormPatterns form;
  final _Fit sadr;
  final _Fit? ajuz;
  final bool musarra;
  final int distance;
  final int cost;

  @override
  int compareTo(_Choice other) {
    var order = distance.compareTo(other.distance);
    if (order != 0) return order;
    order = cost.compareTo(other.cost);
    if (order != 0) return order;
    order = form.meter.rank.compareTo(other.form.meter.rank);
    if (order != 0) return order;
    return form.formIndex.compareTo(other.form.formIndex);
  }
}

/// Measures one half against sets of patterns.
class _Probe {
  _Probe(this.readings) {
    final index = PatternIndex.instance;
    _distance = index.distancesFrom(readings.first.symbols);
    _exact = Int32List(index.symbolIds.length)
      ..fillRange(0, index.symbolIds.length, -1);
    for (var i = readings.length - 1; i >= 0; i--) {
      final id = index.symbolIds[readings[i].symbols];
      if (id != null) _exact[id] = i;
    }
  }

  /// The readings of the half, default first.
  final List<AroodReading> readings;

  /// For each pattern, by the number of its symbols: the edit distance from
  /// the default reading.
  late final Int32List _distance;

  /// For each pattern: the first reading that fits it exactly, or -1.
  late final Int32List _exact;

  /// The pattern of [options] nearest to the half; of two equally near, the
  /// one with the lower ranking cost.
  _Fit? closest(Iterable<HalfPattern> options) {
    _Fit? best;
    for (final pattern in options) {
      final reading = _exact[pattern.symbolsId];
      final distance = reading >= 0 ? 0 : _distance[pattern.symbolsId];
      if (best == null ||
          distance < best.distance ||
          (distance == best.distance && pattern.cost < best.pattern.cost)) {
        best = _Fit(pattern, distance, reading >= 0 ? reading : 0);
      }
    }
    return best;
  }

  HalfBreak report(_Fit fit) {
    final reading = readings[fit.readingIndex];
    return HalfBreak(
      reading: reading,
      readingIndex: fit.readingIndex,
      closestSymbols: fit.pattern.symbols,
      closestFeet: MeterMatch._scan(fit.pattern),
      distance: fit.distance,
      mismatch: fit.distance == 0
          ? null
          : _firstMismatch(reading, fit.pattern.symbols),
    );
  }
}

/// The first edit of a shortest way from the symbols of [reading] to
/// [pattern]: it comes right after everything the two have in common.
Mismatch? _firstMismatch(AroodReading reading, String pattern) {
  final verse = reading.symbols;
  final n = verse.length;
  final m = pattern.length;
  var p = 0;
  while (p < n && p < m && verse.codeUnitAt(p) == pattern.codeUnitAt(p)) {
    p++;
  }
  if (p == n && p == m) return null;

  // rest[i][j]: the distance between what follows verse[i] and pattern[j].
  final rest = List.generate(n + 2, (_) => List<int>.filled(m + 2, 0));
  for (var i = n; i >= p; i--) {
    for (var j = m; j >= p; j--) {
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

  const impossible = 1 << 30;
  final drop = p < n ? 1 + rest[p + 1][p] : impossible;
  final add = p < m ? 1 + rest[p][p + 1] : impossible;
  final swap = p < n && p < m ? 1 + rest[p + 1][p + 1] : impossible;
  final least = [drop, add, swap].reduce((a, b) => a < b ? a : b);

  // Of equally short ways, prefer the one that brings the lengths together.
  final _Edit edit;
  if (n > m) {
    edit = drop == least
        ? _Edit.drop
        : (swap == least ? _Edit.swap : _Edit.add);
  } else if (n < m) {
    edit = add == least ? _Edit.add : (swap == least ? _Edit.swap : _Edit.drop);
  } else {
    edit = swap == least
        ? _Edit.swap
        : (drop == least ? _Edit.drop : _Edit.add);
  }

  const moving = 0x2F; // "/"
  final MismatchKind kind;
  switch (edit) {
    case _Edit.drop:
      kind = verse.codeUnitAt(p) == moving
          ? MismatchKind.extraMoving
          : MismatchKind.extraSakin;
    case _Edit.add:
      kind = pattern.codeUnitAt(p) == moving
          ? MismatchKind.missingMoving
          : MismatchKind.missingSakin;
    case _Edit.swap:
      kind = verse.codeUnitAt(p) == moving
          ? MismatchKind.movingForSakin
          : MismatchKind.sakinForMoving;
  }

  final units = reading.units;
  final word = units.isEmpty
      ? 0
      : units[p < units.length ? p : units.length - 1].sourceWordIndex;
  return Mismatch(unitIndex: p, sourceWordIndex: word, kind: kind);
}

enum _Edit { drop, add, swap }
