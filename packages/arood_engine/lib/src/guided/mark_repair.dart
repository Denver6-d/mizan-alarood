part of 'guided_diacritizer.dart';

/// The constants of the search for a mark repair.
class RepairSettings {
  const RepairSettings({
    this.maxWords = 2,
    this.changeCost = 2,
    this.shaddaCost = 0.5,
    this.alternatives = 32,
    this.pairAlternatives = 12,
    this.tripleAlternatives = 5,
  });

  /// The settings the search was calibrated with.
  static const RepairSettings standard = RepairSettings();

  /// The most words whose marks a repair may change. Beyond that the verse
  /// is not one with an error in its marks.
  final int maxWords;

  /// What changing the mark of one letter costs, in nats, before what the
  /// probabilities say of the new mark: the user's marks stand unless the
  /// meter needs them changed.
  final double changeCost;

  /// What doubling a letter the user did not double costs on top of that:
  /// a shadda is forgotten less often than a vowel is mistaken, and one
  /// added makes up for a letter that is not there. Little, though: more,
  /// and a shadda that was forgotten is no longer among the markings
  /// tried.
  final double shaddaCost;

  /// How many other markings of a word are tried when it is the only word
  /// changed, when it is one of two in its half, and one of three.
  final int alternatives;
  final int pairAlternatives;
  final int tripleAlternatives;
}

/// A marking of the letters of a verse that scans, where the verse as it is
/// marked does not: the same words, the marks of a few of them changed.
class MarkRepair {
  MarkRepair._({
    required this.meter,
    required this.form,
    required this.sadr,
    required this.ajuz,
    required List<int> sadrWords,
    required List<int> ajuzWords,
    required this.sadrSymbols,
    required this.ajuzSymbols,
    required this.gain,
  }) : sadrWords = List.unmodifiable(sadrWords),
       ajuzWords = List.unmodifiable(ajuzWords);

  /// The meter and the form the repaired verse scans in: what the engine
  /// makes of [sadr] and [ajuz].
  final Meter meter;
  final MeterForm form;

  /// The verse repaired. Its letters are those that were typed; so are the
  /// marks of every word but those of [sadrWords] and [ajuzWords].
  final String sadr;
  final String ajuz;

  /// The words whose marks were changed, by their place in each half
  /// (counting the words between spaces, from 0).
  final List<int> sadrWords;
  final List<int> ajuzWords;

  /// How each half of the repaired verse scans.
  final String sadrSymbols;
  final String ajuzSymbols;

  /// How much more probable the diacritizer finds the marks of the repair
  /// than those typed, over the words changed: the log of the ratio.
  final double gain;

  /// The [gain] from which a repair is taken to be one of marks typed
  /// wrongly, in nats. Below it the repair may be marks bent to make up
  /// for a letter that is not there (a «الشُّعْرَءُ» for a «الشُّعَرَءُ»
  /// short of its alif, at 3.6): the verse may be short of a letter, not
  /// wrongly marked, and both should be said. Calibrated on set A: below 4,
  /// 77% of the verses short of a letter that are repaired, and 20% of
  /// those with the marks of one or two words wrong.
  static const double confidentGain = 4;

  /// Whether the diacritizer finds the repair likely enough for the verse
  /// to be taken as wrongly marked, and nothing else: [gain] is at least
  /// [confidentGain].
  bool get isConfident => gain >= confidentGain;

  /// How many words the repair changes.
  int get wordsChanged => sadrWords.length + ajuzWords.length;

  @override
  String toString() =>
      '${meter.name} ${form.name}, $wordsChanged words changed: '
      '$sadr / $ajuz';
}

/// Finds mark repairs.
abstract final class MarkRepairer {
  /// The repair of the verse [sadr] / [ajuz] (marked, as typed; [ajuz]
  /// empty for a single line) that changes the marks of the fewest words,
  /// no more than [RepairSettings.maxWords]; null when there is none, or
  /// when the verse scans as it is.
  ///
  /// [probs] is what a diacritizer makes of the letters: one row per
  /// character of the verse without its marks (see
  /// [GuidedDiacritizer.analyze]). The marks typed stand at no cost; each
  /// other mark costs [RepairSettings.changeCost] and what its probability
  /// says. Among the repairs of the fewest words, one in [nearest] (the
  /// meter the verse is nearest to as it is) comes first, then the least
  /// costly.
  ///
  /// Only marks change, never letters; and what is returned is what was
  /// scanned: the engine reads [MarkRepair.sadr] and [MarkRepair.ajuz] in
  /// [MarkRepair.meter]. How likely the diacritizer finds it is
  /// [MarkRepair.gain].
  ///
  /// With [oneHalf], [sadr] is a half typed on its own ([ajuz] empty): it
  /// is repaired into the line of a single-line form or a half of any
  /// other form, and scanned as [analyzeHalf] scans it.
  static MarkRepair? find(
    String sadr,
    String ajuz,
    List<List<double>> probs, {
    Meter? nearest,
    RepairSettings settings = RepairSettings.standard,
    bool oneHalf = false,
  }) {
    final single = ajuz.trim().isEmpty;
    if (oneHalf && !single) {
      throw ArgumentError.value(ajuz, 'ajuz', 'empty for one half');
    }
    final s = _RepairHalf(
      sadr,
      oneHalf ? _Role.half : (single ? _Role.single : _Role.sadr),
    );
    final a = single ? null : _RepairHalf(ajuz, _Role.ajuz);
    final expected = s.base.length + (a == null ? 0 : 1 + a.base.length);
    if (probs.length != expected && !(single && probs.length == expected + 1)) {
      throw ArgumentError.value(
        probs.length,
        'probs',
        'one row per character expected ($expected)',
      );
    }
    // Nothing to repair in a verse that scans.
    if (oneHalf
        ? analyzeHalf(sadr).fits
        : analyzeVerse(sadr, ajuz).best != null) {
      return null;
    }
    s.prepare(probs, 0, settings);
    a?.prepare(probs, s.base.length + 1, settings);

    for (var words = 1; words <= settings.maxWords; words++) {
      final found = <_Repaired>[];
      for (var inSadr = words; inSadr >= 0; inSadr--) {
        final inAjuz = words - inSadr;
        if (a == null && inAjuz > 0) continue;
        final first = s.changed(inSadr, settings);
        if (a == null) {
          for (final x in first) {
            found.add(_Repaired(x, null));
          }
          continue;
        }
        final second = a.changed(inAjuz, settings);
        for (final x in first) {
          for (final y in second) {
            if (x.keys.keys.any(y.keys.containsKey)) {
              found.add(_Repaired(x, y));
            }
          }
        }
      }
      if (found.isEmpty) continue;
      // The least costly first; the engine has the last word on each.
      found.sort((x, y) => x.cost.compareTo(y.cost));
      MarkRepair? best;
      var bestRank = 0.0;
      for (final r in found.take(_verified)) {
        final (Meter, MeterForm, String, String)? scan;
        if (oneHalf) {
          final analysis = analyzeHalf(r.sadr.text);
          // In the meter the half was nearest to, if it scans in it.
          final match =
              analysis.candidates
                  .where((c) => identical(c.meter, nearest))
                  .firstOrNull ??
              analysis.best;
          scan = match == null
              ? null
              : (match.meter, match.form, match.reading.symbols, '');
        } else {
          final analysis = analyzeVerse(r.sadr.text, r.ajuz?.text ?? '');
          // In the meter the verse was nearest to, if it scans in it.
          final match =
              analysis.candidates
                  .where((c) => identical(c.meter, nearest))
                  .firstOrNull ??
              analysis.best;
          scan = match == null
              ? null
              : (
                  match.meter,
                  match.form,
                  match.sadrReading.symbols,
                  match.ajuzReading?.symbols ?? '',
                );
        }
        if (scan == null) continue;
        final (meter, form, sadrSymbols, ajuzSymbols) = scan;
        final rank = (identical(meter, nearest) ? 0 : _otherMeterCost) + r.cost;
        if (best != null && rank >= bestRank) continue;
        bestRank = rank;
        best = MarkRepair._(
          meter: meter,
          form: form,
          sadr: r.sadr.text,
          ajuz: r.ajuz?.text ?? '',
          sadrWords: r.sadr.words,
          ajuzWords: r.ajuz?.words ?? const [],
          sadrSymbols: sadrSymbols,
          ajuzSymbols: ajuzSymbols,
          gain:
              s.gainOf(r.sadr.text, probs) +
              (r.ajuz == null ? 0 : a!.gainOf(r.ajuz!.text, probs)),
        );
      }
      if (best != null) return best;
    }
    return null;
  }

  /// How many of the least costly repairs of a size are given to the
  /// engine.
  static const int _verified = 12;

  /// What a repair in another meter than the nearest costs more, in nats.
  static const double _otherMeterCost = 8;
}

/// One half with some of its words marked otherwise.
class _Changed {
  _Changed(this.text, this.words, this.cost, this.keys);

  final String text;
  final List<int> words;
  final double cost;
  final Map<String, (int, String)> keys;
}

class _Repaired {
  _Repaired(this.sadr, this.ajuz) : cost = sadr.cost + (ajuz?.cost ?? 0);

  final _Changed sadr;
  final _Changed? ajuz;
  final double cost;
}

/// A half of a verse to repair: its words as typed, and for each the other
/// markings of its letters, the least costly first.
class _RepairHalf {
  _RepairHalf(String text, this.role) : words = text.split(' ') {
    final (base: b, :classes) = TashkeelClass.split(text);
    base = b;
    this.classes = classes;
  }

  final _Role role;

  /// The words as typed, with their marks; an empty one where two spaces
  /// meet.
  final List<String> words;
  late final String base;
  late final List<TashkeelClass> classes;

  /// For each word, its other markings and what each costs.
  final List<List<(String, double)>> _others = [];
  static final _search = _Search(GuidedSettings.standard);
  final Map<int, List<_Changed>> _memo = {};

  /// Where the rows of this half begin in the rows of the verse.
  int _offset = 0;

  /// How much more probable the diacritizer finds the marks of [text]
  /// (this half with some words marked otherwise) than those typed.
  double gainOf(String text, List<List<double>> probs) {
    double log(double p) => math.log(p < 1e-12 ? 1e-12 : p);
    final now = TashkeelClass.split(text).classes;
    var gain = 0.0;
    for (var i = 0; i < classes.length; i++) {
      if (now[i] == classes[i]) continue;
      final row = probs[_offset + i];
      gain += log(row[now[i].index]) - log(row[classes[i].index]);
    }
    return gain;
  }

  void prepare(List<List<double>> probs, int offset, RepairSettings settings) {
    _offset = offset;
    const marking = GuidedSettings(
      bareAlifCost: null,
      articleAlifCost: null,
      finalYaCost: null,
      rescuePower: null,
    );
    final keep = math.exp(-settings.changeCost);
    final doubled = math.exp(-settings.shaddaCost);
    bool hasShadda(TashkeelClass c) => c.marks.contains(ch.shadda);
    var at = 0;
    for (final word in base.split(' ')) {
      final others = <(String, double)>[];
      if (word.isNotEmpty) {
        // The mark typed stands; another costs the change, and what the
        // diacritizer thinks of it.
        final rows = [
          for (var i = at; i < at + word.length; i++)
            [
              for (final c in TashkeelClass.values)
                if (c == classes[i])
                  1.0
                else
                  keep *
                      (hasShadda(c) && !hasShadda(classes[i]) ? doubled : 1) *
                      probs[offset + i][c.index],
            ],
        ];
        final half = _Half(word, rows, marking);
        final typed = words[_others.length];
        for (var n = 0; n <= settings.alternatives; n++) {
          final reading = half.next();
          if (reading == null) break;
          if (reading.text == typed) continue;
          others.add((reading.text, half.baseLogP - reading.logP));
        }
      }
      _others.add(others);
      at += word.length + 1;
    }
  }

  /// The half with [count] of its words marked otherwise, for every such
  /// marking that fits some pattern (any at all for [count] 0... of those
  /// tried), with what it fits.
  List<_Changed> changed(int count, RepairSettings settings) =>
      _memo[count] ??= [..._changed(count, settings)];

  Iterable<_Changed> _changed(int count, RepairSettings settings) sync* {
    final limit = switch (count) {
      0 || 1 => settings.alternatives,
      2 => settings.pairAlternatives,
      _ => settings.tripleAlternatives,
    };
    final picked = <int>[];
    final texts = [...words];
    Iterable<_Changed> from(int start, double cost) sync* {
      if (picked.length == count) {
        final text = texts.join(' ');
        final keys = _search.halfKeys(text, role);
        if (keys.isNotEmpty) yield _Changed(text, [...picked], cost, keys);
        return;
      }
      for (var w = start; w < words.length; w++) {
        picked.add(w);
        for (final (other, otherCost) in _others[w].take(limit)) {
          texts[w] = other;
          yield* from(w + 1, cost + otherCost);
        }
        texts[w] = words[w];
        picked.removeLast();
      }
    }

    yield* from(0, 0);
  }
}
