/// Meter-guided diacritization: from the probabilities a diacritizer gives
/// the marks of each letter, the most probable readings of a verse that the
/// engine scans, ranked, with how sure the answer is.
///
/// The engine knows no model: it takes one row of probabilities per
/// character, over the fifteen [TashkeelClass]es.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../analysis.dart' show maxReadingsTried;
import '../aroodi_writer.dart';
import '../chars.dart' as ch;
import '../meters/meter.dart';
import '../meters/pattern_index.dart';
import '../model.dart';
import 'tashkeel_class.dart';

/// The constants of the search.
class GuidedSettings {
  const GuidedSettings({
    this.groupsPerLetter = 3,
    this.threshold = 1.0,
    this.cap = 2000,
    this.candidates = 5,
    this.batch = 48,
    this.alpha = 0.25,
    this.beta = 0,
    this.certainMargin = 6,
  });

  /// The settings the search was tuned with.
  static const GuidedSettings standard = GuidedSettings();

  /// How many [TashkeelGroup]s each letter keeps, the most probable first.
  final int groupsPerLetter;

  /// A group beyond the first is kept only when its probability is within
  /// this of the best one's. At 1 nothing is dropped this way.
  final double threshold;

  /// The most readings of each half that are enumerated.
  final int cap;

  /// How many scanning readings of the verse are collected and ranked.
  final int candidates;

  /// How many readings of a half are enumerated at a time.
  final int batch;

  /// The weight of the engine's cost (زحافات and علل) in the score.
  final double alpha;

  /// The weight of the meter prior in the score.
  final double beta;

  /// The least margin between the best meter and the next for the answer
  /// to be [GuidedConfidence.certain].
  final double certainMargin;
}

/// How sure an answer is.
enum GuidedConfidence {
  /// One meter only, or far ahead of the next: say it.
  certain,

  /// The best of two or more close meters: show the first two.
  likely,

  /// No reading within reach scans.
  none,
}

/// One meter a verse can be read in, with its best reading.
class GuidedMeter {
  const GuidedMeter._({
    required this.meter,
    required this.form,
    required this.isMusarra,
    required this.sadr,
    required this.ajuz,
    required this.cost,
    required this.score,
    required this.logProbability,
    required this.depth,
  });

  final Meter meter;
  final MeterForm form;

  /// The first half ends in the very ضرب of the second (تصريع).
  final bool isMusarra;

  /// The best reading in this meter: each half with a mark on every letter
  /// that takes one. [ajuz] is empty for a single line.
  final String sadr;
  final String ajuz;

  /// The engine's cost of the match: what its زحافات and علل cost.
  final int cost;

  /// What the readings are ranked by: [logProbability] - alpha * [cost]
  /// + beta * prior(meter).
  final double score;

  /// The log-probability of the reading, summed over the prosodic groups of
  /// its letters.
  final double logProbability;

  /// Where the reading of each half stands among the readings of that half,
  /// most probable first, added together: 0 when the most probable reading
  /// scans.
  final int depth;

  @override
  bool operator ==(Object other) =>
      other is GuidedMeter &&
      identical(other.meter, meter) &&
      identical(other.form, form) &&
      other.isMusarra == isMusarra &&
      other.sadr == sadr &&
      other.ajuz == ajuz &&
      other.cost == cost &&
      other.score == score &&
      other.logProbability == logProbability &&
      other.depth == depth;

  @override
  int get hashCode => Object.hash(
    meter,
    form,
    isMusarra,
    sadr,
    ajuz,
    cost,
    score,
    logProbability,
    depth,
  );

  @override
  String toString() =>
      '${meter.name} ${form.name}${isMusarra ? ' (مصرّع)' : ''} '
      'score ${score.toStringAsFixed(3)}, cost $cost, depth $depth: '
      '$sadr${ajuz.isEmpty ? '' : ' / $ajuz'}';
}

/// What the search found for one verse. Immutable.
class GuidedResult {
  GuidedResult._({
    required List<GuidedMeter> meters,
    required this.confidence,
    required this.margin,
    required this.readingsTried,
  }) : meters = List.unmodifiable(meters);

  /// The meters the verse scans in, best first, each once.
  final List<GuidedMeter> meters;

  final GuidedConfidence confidence;

  /// The score of the best meter less that of the next one: finite and not
  /// negative when two meters or more scan, [double.infinity] when only one
  /// does, null when none does. Never NaN (the probabilities are checked).
  ///
  /// Not a JSON number when infinite: encode it with care.
  final double? margin;

  /// How many readings of the halves were enumerated.
  final int readingsTried;

  /// The answer; null when nothing scans.
  GuidedMeter? get best => meters.isEmpty ? null : meters.first;

  /// What to show: the best meter when [GuidedConfidence.certain], the best
  /// two when [GuidedConfidence.likely], nothing otherwise.
  List<GuidedMeter> get shortlist => switch (confidence) {
    GuidedConfidence.certain => meters.take(1).toList(),
    GuidedConfidence.likely => meters.take(2).toList(),
    GuidedConfidence.none => const [],
  };

  @override
  bool operator ==(Object other) {
    if (other is! GuidedResult ||
        other.confidence != confidence ||
        other.margin != margin ||
        other.readingsTried != readingsTried ||
        other.meters.length != meters.length) {
      return false;
    }
    for (var i = 0; i < meters.length; i++) {
      if (other.meters[i] != meters[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(confidence, margin, readingsTried, Object.hashAll(meters));

  @override
  String toString() =>
      '${confidence.name} (margin $margin, $readingsTried readings): '
      '${meters.join('; ')}';
}

/// Finds the most probable readings of a verse that scan.
abstract final class GuidedDiacritizer {
  /// Searches the readings of a verse for the ones that scan.
  ///
  /// [sadrBase] and [ajuzBase] are the halves with no marks (see
  /// [TashkeelClass.split]); [ajuzBase] is empty for a single line. [probs]
  /// has one row per character of `sadrBase + ' ' + ajuzBase` (of
  /// [sadrBase] alone for a single line; a last row for the space is then
  /// allowed and ignored), each with one probability per [TashkeelClass],
  /// in the order of [TashkeelClass.values].
  ///
  /// Each letter keeps its most probable prosodic groups; the readings of
  /// each half are enumerated from the most probable down, and the most
  /// probable pairs the engine finds a meter for are ranked by their
  /// log-probability, the cost of the match and the prior of the meter.
  static GuidedResult analyze(
    String sadrBase,
    String ajuzBase,
    List<List<double>> probs, {
    GuidedSettings settings = GuidedSettings.standard,
  }) {
    final single = ajuzBase.isEmpty;
    final expected = single
        ? sadrBase.length
        : sadrBase.length + 1 + ajuzBase.length;
    if (probs.length != expected && !(single && probs.length == expected + 1)) {
      throw ArgumentError.value(
        probs.length,
        'probs',
        'one row per character expected ($expected)',
      );
    }
    for (final row in probs) {
      if (row.length != TashkeelClass.values.length) {
        throw ArgumentError.value(
          row.length,
          'probs',
          'one probability per TashkeelClass expected '
              '(${TashkeelClass.values.length})',
        );
      }
      // A NaN or an infinity would make the scores, and so the margin,
      // NaN: they are refused here, and the margin is then always a finite
      // number, infinity or null.
      for (final p in row) {
        if (!p.isFinite || p < 0) {
          throw ArgumentError.value(
            p,
            'probs',
            'probabilities must be finite and not negative',
          );
        }
      }
    }

    final search = _Search(settings);
    final sadr = _Half(sadrBase, probs.sublist(0, sadrBase.length), settings);
    if (single) return search.single(sadr);
    final ajuz = _Half(
      ajuzBase,
      probs.sublist(sadrBase.length + 1, expected),
      settings,
    );
    return search.pair(sadr, ajuz);
  }
}

// ------------------------------------------------------------- readings ---

/// A mark a letter keeps, and what it costs against the best one.
class _Option {
  const _Option(this.cost, this.cls);

  final double cost;
  final TashkeelClass cls;
}

const _noMark = [_Option(0, TashkeelClass.none)];
const double _eps = 1e-12;

/// The readings of one half, most probable first.
class _Half {
  _Half(this.base, List<List<double>> rows, GuidedSettings settings) {
    for (var i = 0; i < base.length; i++) {
      final options = _options(base.codeUnitAt(i), rows[i], settings);
      choices.add(options);
      best.add(options.first.cls);
      if (options.length > 1) open.add(i);
    }
    _heap.add(_State(0, Uint8List(open.length), -1));
  }

  final String base;
  final List<List<_Option>> choices = [];
  final List<TashkeelClass> best = [];

  /// The characters that have more than one option.
  final List<int> open = [];

  /// The log-probability of the most probable reading.
  double baseLogP = 0;

  final _Heap<_State> _heap = _Heap(_State.compare);

  /// The groups a character keeps: its most probable ones, each written
  /// with its most probable class.
  List<_Option> _options(int unit, List<double> p, GuidedSettings settings) {
    if (!ch.isArabicLetter(unit)) return _noMark;
    final groups = TashkeelGroup.values.length;
    final mass = List<double>.filled(groups, 0);
    final top = List<double>.filled(groups, -1);
    final rep = List<TashkeelClass>.filled(groups, TashkeelClass.none);
    for (final cls in TashkeelClass.values) {
      final g = cls.group.index;
      final value = p[cls.index];
      mass[g] = mass[g] + value;
      if (value > top[g]) {
        top[g] = value;
        rep[g] = cls;
      }
    }
    // Most probable first; equal masses by the marks, the larger first.
    final ranked = [for (var g = 0; g < groups; g++) g]
      ..sort((a, b) {
        final order = mass[b].compareTo(mass[a]);
        return order != 0 ? order : rep[b].marks.compareTo(rep[a].marks);
      });
    final first = ranked.first;
    final kept = [first];
    for (final g in ranked.skip(1).take(settings.groupsPerLetter - 1)) {
      if (mass[first] - mass[g] <= settings.threshold && mass[g] > 0) {
        kept.add(g);
      }
    }
    final best = math.max(mass[first], _eps);
    baseLogP += math.log(best);
    return [
      for (final g in kept)
        _Option(math.log(best) - math.log(math.max(mass[g], _eps)), rep[g]),
    ];
  }

  /// The next most probable reading, or null when there is none.
  ///
  /// Every combination of options comes out once, in order of its total
  /// cost: a state raises the option of the position it last raised, or
  /// raises a later position from its first option to its second.
  _Reading? next() {
    if (_heap.isEmpty) return null;
    final s = _heap.removeFirst();
    final classes = List<TashkeelClass>.of(best);
    for (var n = 0; n < open.length; n++) {
      classes[open[n]] = choices[open[n]][s.state[n]].cls;
    }
    if (s.last >= 0 && s.state[s.last] + 1 < choices[open[s.last]].length) {
      final options = choices[open[s.last]];
      final raised = Uint8List.fromList(s.state);
      raised[s.last] += 1;
      final step = options[raised[s.last]].cost - options[s.state[s.last]].cost;
      _heap.add(_State(s.cost + step, raised, s.last));
    }
    for (var n = s.last + 1; n < open.length; n++) {
      final raised = Uint8List.fromList(s.state);
      raised[n] = 1;
      _heap.add(_State(s.cost + choices[open[n]][1].cost, raised, n));
    }
    return _Reading(baseLogP - s.cost, _write(classes));
  }

  String _write(List<TashkeelClass> classes) {
    final text = StringBuffer();
    for (var i = 0; i < base.length; i++) {
      text.writeCharCode(base.codeUnitAt(i));
      text.write(classes[i].marks);
    }
    return text.toString();
  }
}

class _State {
  _State(this.cost, this.state, this.last);

  final double cost;
  final Uint8List state;
  final int last;

  static int compare(_State a, _State b) {
    final order = a.cost.compareTo(b.cost);
    if (order != 0) return order;
    for (var n = 0; n < a.state.length; n++) {
      if (a.state[n] != b.state[n]) return a.state[n] - b.state[n];
    }
    return a.last - b.last;
  }
}

class _Reading {
  _Reading(this.logP, this.text);

  final double logP;
  final String text;

  /// What the half fits, by pairing key; set once the engine has seen it.
  late final Map<String, int> keys;
}

/// The readings of a half taken so far, and a look at the next one.
class _Lister {
  _Lister(this.half, this.cap) {
    _pull();
  }

  final _Half half;
  final int cap;
  final List<_Reading> items = [];
  _Reading? _next;
  bool done = false;

  void _pull() {
    if (items.length >= cap) {
      _next = null;
      done = true;
      return;
    }
    _next = half.next();
    if (_next == null) done = true;
  }

  List<_Reading> take(int n) {
    final out = <_Reading>[];
    while (!done && out.length < n) {
      out.add(_next!);
      items.add(_next!);
      _pull();
    }
    return out;
  }

  double get first => items.isNotEmpty ? items.first.logP : _next!.logP;

  double get frontier => done ? double.negativeInfinity : _next!.logP;
}

// ---------------------------------------------------------------- search ---

enum _Role { sadr, ajuz, single }

/// A match of a candidate: a form of a meter and its cost.
class _Match {
  const _Match(this.patterns, this.cost, this.isMusarra);

  final FormPatterns patterns;
  final int cost;
  final bool isMusarra;

  /// The order the engine ranks matches in: cost, the rank of the meter,
  /// the order of the forms, a regular match before تصريع.
  static int compare(_Match a, _Match b) {
    var order = a.cost.compareTo(b.cost);
    if (order != 0) return order;
    order = a.patterns.meter.rank.compareTo(b.patterns.meter.rank);
    if (order != 0) return order;
    order = a.patterns.formIndex.compareTo(b.patterns.formIndex);
    if (order != 0) return order;
    if (a.isMusarra != b.isMusarra) return a.isMusarra ? 1 : -1;
    return 0;
  }
}

/// A scanning reading of the verse.
class _Candidate {
  _Candidate(this.logP, this.sadr, this.ajuz, this.depth, this.matches);

  final double logP;
  final String sadr;
  final String ajuz;
  final int depth;
  final List<_Match> matches;
}

class _Search {
  _Search(this.settings);

  final GuidedSettings settings;
  static const _writer = AroodiWriter();

  /// What a half fits, by the keys that pair two halves: "G:form:group" for
  /// an عروض group (a first half) or the ضرب of one (a second half),
  /// "D:form:group:entry" for a ضرب (a second half, or a first half in
  /// تصريع), "S:form:entry" for a single line. Each with its least cost.
  Map<String, int> halfKeys(String text, _Role role) {
    final index = PatternIndex.instance;
    final half = _writer.convertHalf(
      text,
      position: role == _Role.ajuz ? HalfPosition.ajuz : HalfPosition.sadr,
    );
    final keys = <String, int>{};
    void add(String key, int cost) {
      final old = keys[key];
      if (old == null || cost < old) keys[key] = cost;
    }

    if (half.units.isEmpty) return keys;
    final seen = <String>{};
    for (final reading in half.readings(max: maxReadingsTried)) {
      final symbols = reading.symbols;
      if (!seen.add(symbols)) continue;
      switch (role) {
        case _Role.sadr:
          for (final p in index.arud[symbols] ?? const <HalfPattern>[]) {
            add('G:${p.formId}:${p.group}', p.cost);
          }
          for (final p in index.darb[symbols] ?? const <HalfPattern>[]) {
            add('D:${p.formId}:${p.group}:${p.entry}', p.cost);
          }
        case _Role.ajuz:
          for (final p in index.darb[symbols] ?? const <HalfPattern>[]) {
            add('D:${p.formId}:${p.group}:${p.entry}', p.cost);
            add('G:${p.formId}:${p.group}', p.cost);
          }
        case _Role.single:
          for (final p in index.single[symbols] ?? const <HalfPattern>[]) {
            add('S:${p.formId}:${p.entry}', p.cost);
          }
      }
    }
    return keys;
  }

  static FormPatterns _form(String key) =>
      PatternIndex.instance.forms[int.parse(key.split(':')[1])];

  /// The matches of a pair of halves. As in the engine, a تصريع match is
  /// dropped for a form the pair already fits regularly.
  List<_Match> _pairMatches(Map<String, int> s, Map<String, int> a) {
    final regular = <_Match>[];
    final musarra = <_Match>[];
    for (final key in s.keys) {
      final other = a[key];
      if (other == null) continue;
      final match = _Match(_form(key), s[key]! + other, key.startsWith('D'));
      (match.isMusarra ? musarra : regular).add(match);
    }
    final forms = {for (final m in regular) m.patterns.formId};
    return [
      ...regular,
      ...musarra.where((m) => !forms.contains(m.patterns.formId)),
    ];
  }

  GuidedResult single(_Half half) {
    final lister = _Lister(half, settings.cap);
    final found = <_Candidate>[];
    while (!lister.done && found.length < settings.candidates) {
      final start = lister.items.length;
      final batch = lister.take(settings.batch);
      for (var n = 0; n < batch.length; n++) {
        final reading = batch[n];
        final keys = halfKeys(reading.text, _Role.single);
        if (keys.isEmpty || found.length >= settings.candidates) continue;
        found.add(
          _Candidate(reading.logP, reading.text, '', start + n, [
            for (final MapEntry(:key, :value) in keys.entries)
              _Match(_form(key), value, false),
          ]),
        );
      }
    }
    return _rank(found, lister.items.length);
  }

  GuidedResult pair(_Half sadr, _Half ajuz) {
    final s = _Lister(sadr, settings.cap);
    final a = _Lister(ajuz, settings.cap);
    final topS = s.first;
    final topA = a.first;
    final sBy = <String, List<int>>{};
    final aBy = <String, List<int>>{};
    var pairs = <_Pair>[];
    while (true) {
      for (final (lister, role, by) in [
        (s, _Role.sadr, sBy),
        (a, _Role.ajuz, aBy),
      ]) {
        final start = lister.items.length;
        final batch = lister.take(settings.batch);
        for (var n = 0; n < batch.length; n++) {
          final reading = batch[n];
          reading.keys = halfKeys(reading.text, role);
          for (final key in reading.keys.keys) {
            (by[key] ??= []).add(start + n);
          }
        }
      }
      pairs = _bestPairs(s.items, a.items, sBy, aBy);
      final bound = math.max(topS + a.frontier, s.frontier + topA);
      if (pairs.length >= settings.candidates && pairs.last.logP >= bound) {
        break;
      }
      if (s.done && a.done) break;
    }
    return _rank([
      for (final p in pairs)
        _Candidate(
          p.logP,
          s.items[p.i].text,
          a.items[p.j].text,
          p.i + p.j,
          _pairMatches(s.items[p.i].keys, a.items[p.j].keys),
        ),
    ], s.items.length + a.items.length);
  }

  /// The most probable pairs of readings that share a key, best first: the
  /// readings listed under each key are in order of probability, and one
  /// heap merges all the keys.
  List<_Pair> _bestPairs(
    List<_Reading> sItems,
    List<_Reading> aItems,
    Map<String, List<int>> sBy,
    Map<String, List<int>> aBy,
  ) {
    final heap = _Heap<_Step>(_Step.compare);
    for (final MapEntry(:key, value: si) in sBy.entries) {
      final aj = aBy[key];
      if (aj == null) continue;
      heap.add(_Step(sItems[si[0]].logP + aItems[aj[0]].logP, key, 0, 0));
    }
    final pushed = <String>{};
    final seen = <int>{};
    final out = <_Pair>[];
    while (heap.isNotEmpty && out.length < settings.candidates) {
      final step = heap.removeFirst();
      final si = sBy[step.key]!;
      final aj = aBy[step.key]!;
      final i = si[step.x];
      final j = aj[step.y];
      if (seen.add(i * (settings.cap + 1) + j)) {
        out.add(_Pair(step.sum, i, j));
      }
      for (final (nx, ny) in [(step.x + 1, step.y), (step.x, step.y + 1)]) {
        if (nx < si.length &&
            ny < aj.length &&
            pushed.add('${step.key}|$nx|$ny')) {
          heap.add(
            _Step(sItems[si[nx]].logP + aItems[aj[ny]].logP, step.key, nx, ny),
          );
        }
      }
    }
    return out;
  }

  /// Scores every match of every candidate and ranks the meters.
  GuidedResult _rank(List<_Candidate> found, int tried) {
    final scored = <_Scored>[];
    for (var n = 0; n < found.length; n++) {
      final c = found[n];
      final matches = [...c.matches]..sort(_Match.compare);
      for (var m = 0; m < matches.length; m++) {
        final match = matches[m];
        final rank = match.patterns.meter.rank;
        final score =
            c.logP -
            settings.alpha * match.cost +
            settings.beta * ((16 - rank) / 15);
        scored.add(_Scored(score, n, m, c, match));
      }
    }
    scored.sort(_Scored.compare);

    final meters = <GuidedMeter>[];
    final seen = <Meter>{};
    for (final s in scored) {
      final patterns = s.match.patterns;
      if (!seen.add(patterns.meter)) continue;
      meters.add(
        GuidedMeter._(
          meter: patterns.meter,
          form: patterns.form,
          isMusarra: s.match.isMusarra,
          sadr: s.candidate.sadr,
          ajuz: s.candidate.ajuz,
          cost: s.match.cost,
          score: s.score,
          logProbability: s.candidate.logP,
          depth: s.candidate.depth,
        ),
      );
    }
    // Every case, each on its own:
    //   no meter       -> none, no margin;
    //   one meter      -> certain, an infinite margin;
    //   two or more    -> certain when the margin reaches certainMargin,
    //                     likely below it.
    final (GuidedConfidence confidence, double? margin) = switch (meters) {
      [] => (GuidedConfidence.none, null),
      [_] => (GuidedConfidence.certain, double.infinity),
      [final first, final second, ...] => () {
        final margin = first.score - second.score;
        // The scores are finite and sorted best first.
        assert(margin.isFinite && margin >= 0, 'margin $margin');
        return (
          margin >= settings.certainMargin
              ? GuidedConfidence.certain
              : GuidedConfidence.likely,
          margin,
        );
      }(),
    };
    return GuidedResult._(
      meters: meters,
      confidence: confidence,
      margin: margin,
      readingsTried: tried,
    );
  }
}

class _Pair {
  const _Pair(this.logP, this.i, this.j);

  final double logP;
  final int i;
  final int j;
}

class _Step {
  const _Step(this.sum, this.key, this.x, this.y);

  final double sum;
  final String key;
  final int x;
  final int y;

  /// The larger sum first; then by key and positions, so that equal sums
  /// always come out in the same order.
  static int compare(_Step a, _Step b) {
    var order = b.sum.compareTo(a.sum);
    if (order != 0) return order;
    order = a.key.compareTo(b.key);
    if (order != 0) return order;
    order = a.x - b.x;
    return order != 0 ? order : a.y - b.y;
  }
}

class _Scored {
  const _Scored(this.score, this.n, this.m, this.candidate, this.match);

  final double score;
  final int n;
  final int m;
  final _Candidate candidate;
  final _Match match;

  /// The higher score first; then the lower cost, the more common meter,
  /// the more probable candidate and the order of its matches.
  static int compare(_Scored a, _Scored b) {
    var order = b.score.compareTo(a.score);
    if (order != 0) return order;
    order = a.match.cost.compareTo(b.match.cost);
    if (order != 0) return order;
    order = a.match.patterns.meter.rank.compareTo(b.match.patterns.meter.rank);
    if (order != 0) return order;
    order = a.n - b.n;
    return order != 0 ? order : a.m - b.m;
  }
}

/// A binary min-heap under [compare].
class _Heap<T> {
  _Heap(this.compare);

  final int Function(T a, T b) compare;
  final List<T> _items = [];

  bool get isEmpty => _items.isEmpty;
  bool get isNotEmpty => _items.isNotEmpty;

  void add(T item) {
    _items.add(item);
    var i = _items.length - 1;
    while (i > 0) {
      final parent = (i - 1) >> 1;
      if (compare(_items[i], _items[parent]) >= 0) break;
      final t = _items[i];
      _items[i] = _items[parent];
      _items[parent] = t;
      i = parent;
    }
  }

  T removeFirst() {
    final first = _items.first;
    final last = _items.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = last;
      var i = 0;
      while (true) {
        final l = 2 * i + 1;
        final r = l + 1;
        var m = i;
        if (l < _items.length && compare(_items[l], _items[m]) < 0) m = l;
        if (r < _items.length && compare(_items[r], _items[m]) < 0) m = r;
        if (m == i) break;
        final t = _items[i];
        _items[i] = _items[m];
        _items[m] = t;
        i = m;
      }
    }
    return first;
  }
}
