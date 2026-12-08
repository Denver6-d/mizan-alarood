import 'dart:typed_data';

import 'foot.dart';
import 'meter.dart';
import 'meters.dart';

/// Where in a verse a pattern belongs.
enum PatternRole {
  /// A first half: حشو + عروض.
  arud,

  /// A second half: حشو + ضرب.
  darb,

  /// The one line of a single-line form.
  single,
}

/// A foot of a pattern: the base foot and the shape it takes.
class PatternFoot {
  const PatternFoot(this.foot, this.variant);

  final Foot foot;
  final FootVariant variant;

  int get cost => foot.costOf(variant);
}

/// One valid sequence of symbols for a half of one form, with the feet that
/// produce it.
class HalfPattern {
  HalfPattern({
    required this.meter,
    required this.form,
    required this.formId,
    required this.formIndex,
    required this.role,
    required this.group,
    required this.entry,
    required List<PatternFoot> feet,
  }) : feet = List.unmodifiable(feet),
       symbols = feet.map((f) => f.variant.symbols).join(),
       cost = feet.fold(0, (sum, f) => sum + f.cost),
       feetKey = feet.map((f) => '${f.foot.name}:${f.variant.key}').join('|');

  final Meter meter;
  final MeterForm form;

  /// A number that identifies [form] among all forms of all meters.
  final int formId;

  /// The position of [form] among the forms of [meter].
  final int formIndex;

  final PatternRole role;

  /// Index of the عروض group the pattern belongs to; -1 for a single-line
  /// form.
  final int group;

  /// Index of the ضرب within its group (or among the last feet of a
  /// single-line form); -1 for a first half.
  final int entry;

  final List<PatternFoot> feet;
  final String symbols;

  /// The sum of the ranking costs of the feet.
  final int cost;

  /// Identifies the feet, whatever group the pattern was built for.
  final String feetKey;

  /// The number [PatternIndex] gives to [symbols]. Patterns with the same
  /// symbols share it.
  late final int symbolsId;
}

/// The patterns of one form, grouped the way the pairing rules need them.
class FormPatterns {
  FormPatterns(this.meter, this.form, this.formId, this.formIndex);

  final Meter meter;
  final MeterForm form;
  final int formId;
  final int formIndex;

  /// First halves, by عروض group.
  final List<List<HalfPattern>> arudByGroup = [];

  /// Second halves, by عروض group and then by ضرب.
  final List<List<List<HalfPattern>>> darbByGroup = [];

  /// Lines of a single-line form, by last foot.
  final List<List<HalfPattern>> singleByEntry = [];

  Iterable<HalfPattern> get all sync* {
    for (final group in arudByGroup) {
      yield* group;
    }
    for (final group in darbByGroup) {
      for (final entry in group) {
        yield* entry;
      }
    }
    for (final entry in singleByEntry) {
      yield* entry;
    }
  }
}

/// Every valid pattern of every form, ready for exact lookup.
///
/// Built once, the first time it is needed.
class PatternIndex {
  PatternIndex._();

  static final PatternIndex instance = PatternIndex._().._build();

  /// First halves by symbols.
  final Map<String, List<HalfPattern>> arud = {};

  /// Second halves by symbols.
  final Map<String, List<HalfPattern>> darb = {};

  /// Lines of single-line forms by symbols.
  final Map<String, List<HalfPattern>> single = {};

  /// The patterns of every form, in table order.
  final List<FormPatterns> forms = [];

  /// The number of patterns built for [meter].
  int patternCount(Meter meter) => forms
      .where((form) => identical(form.meter, meter))
      .fold(0, (count, form) => count + form.all.length);

  /// The number of patterns built for all meters.
  int get totalPatternCount =>
      forms.fold(0, (count, form) => count + form.all.length);

  void _build() {
    var formId = 0;
    for (final meter in meters) {
      for (var f = 0; f < meter.forms.length; f++) {
        final form = meter.forms[f];
        final patterns = FormPatterns(meter, form, formId++, f);
        final hashw = _combinations(form.hashw);

        List<HalfPattern> build(
          PatternRole role,
          int group,
          int entry,
          Slot last,
          Map<String, List<HalfPattern>> index,
        ) {
          final built = <HalfPattern>[];
          for (final variant in last.variants) {
            for (final feet in hashw) {
              final pattern = HalfPattern(
                meter: meter,
                form: form,
                formId: patterns.formId,
                formIndex: f,
                role: role,
                group: group,
                entry: entry,
                feet: [...feet, PatternFoot(last.foot, variant)],
              );
              built.add(pattern);
              (index[pattern.symbols] ??= []).add(pattern);
              pattern.symbolsId = symbolIds.putIfAbsent(
                pattern.symbols,
                () => symbolIds.length,
              );
            }
          }
          return built;
        }

        for (var e = 0; e < form.finals.length; e++) {
          patterns.singleByEntry.add(
            build(PatternRole.single, -1, e, form.finals[e], single),
          );
        }
        for (var g = 0; g < form.aruds.length; g++) {
          final group = form.aruds[g];
          patterns.arudByGroup.add(
            build(PatternRole.arud, g, -1, group.arud, arud),
          );
          patterns.darbByGroup.add([
            for (var e = 0; e < group.durub.length; e++)
              build(PatternRole.darb, g, e, group.durub[e], darb),
          ]);
        }
        forms.add(patterns);
      }
    }
    symbolIds.forEach(_addToTrie);
  }

  // ------------------------------------------------- distances to all ---

  /// The number of every distinct string of symbols among the patterns.
  final Map<String, int> symbolIds = {};

  /// A trie of those strings. Node 0 is the root; for each node, the child
  /// reached by "/" and by "0" (-1 for none) and the number of the string
  /// that ends there (-1 for none).
  final List<int> _slashChild = [-1];
  final List<int> _zeroChild = [-1];
  final List<int> _endsAt = [-1];
  int _longest = 0;

  static const int _slash = 0x2F;

  void _addToTrie(String symbols, int id) {
    var node = 0;
    for (final code in symbols.codeUnits) {
      final children = code == _slash ? _slashChild : _zeroChild;
      if (children[node] < 0) {
        children[node] = _endsAt.length;
        _slashChild.add(-1);
        _zeroChild.add(-1);
        _endsAt.add(-1);
      }
      node = children[node];
    }
    _endsAt[node] = id;
    if (symbols.length > _longest) _longest = symbols.length;
  }

  /// The edit distance (add, drop or swap one symbol) from [verse] to every
  /// pattern, indexed by [HalfPattern.symbolsId].
  ///
  /// Patterns that begin alike share the work: the trie is walked once, and
  /// each node extends the column of distances of its parent by one symbol.
  Int32List distancesFrom(String verse) {
    final codes = verse.codeUnits;
    final n = codes.length;
    final width = n + 1;
    // One column per depth: columns[d * width + i] is the distance between
    // the first i symbols of the verse and the d symbols on the path.
    final columns = Int32List((_longest + 1) * width);
    for (var i = 0; i <= n; i++) {
      columns[i] = i;
    }
    final distances = Int32List(symbolIds.length);

    void visit(int node, int depth) {
      final here = depth * width;
      final id = _endsAt[node];
      if (id >= 0) distances[id] = columns[here + n];

      void descend(int child, int code) {
        if (child < 0) return;
        final next = here + width;
        columns[next] = depth + 1;
        for (var i = 1; i <= n; i++) {
          var least = columns[here + i - 1] + (codes[i - 1] == code ? 0 : 1);
          final add = columns[here + i] + 1;
          if (add < least) least = add;
          final drop = columns[next + i - 1] + 1;
          if (drop < least) least = drop;
          columns[next + i] = least;
        }
        visit(child, depth + 1);
      }

      descend(_slashChild[node], _slash);
      descend(_zeroChild[node], 0x30);
    }

    visit(0, 0);
    return distances;
  }

  /// Every way of filling [slots], one variant per slot.
  static List<List<PatternFoot>> _combinations(List<Slot> slots) {
    var combinations = <List<PatternFoot>>[[]];
    for (final slot in slots) {
      combinations = [
        for (final prefix in combinations)
          for (final variant in slot.variants)
            [...prefix, PatternFoot(slot.foot, variant)],
      ];
    }
    return combinations;
  }
}
