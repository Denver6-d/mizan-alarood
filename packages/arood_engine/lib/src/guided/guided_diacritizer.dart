/// Meter-guided diacritization: from the probabilities a diacritizer gives
/// the marks of each letter, the most probable readings of a verse that the
/// engine scans, ranked, with how sure the answer is.
///
/// The engine knows no model: it takes one row of probabilities per
/// character, over the fifteen [TashkeelClass]es.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../analysis.dart' show analyzeVerse, maxReadingsTried;
import '../aroodi_writer.dart';
import '../half_analysis.dart' show analyzeHalf;
import '../chars.dart' as ch;
import '../meters/meter.dart';
import '../meters/pattern_index.dart';
import '../model.dart';
import 'tashkeel_class.dart';

part 'mark_repair.dart';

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
    this.bareAlifCost = 0.5,
    this.articleAlifCost = -1,
    this.finalYaCost = 1,
    this.rescuePower = 0.5,
    this.rescueGroups = 6,
    this.rescueCap = 2000,
    this.decided = true,
  });

  /// The settings the search was tuned with.
  static const GuidedSettings standard = GuidedSettings();

  /// [standard] without the readings of ambiguous spelling and without
  /// the second pass: the search as its reference implementation ran it.
  static const GuidedSettings reference = GuidedSettings(
    bareAlifCost: null,
    articleAlifCost: null,
    finalYaCost: null,
    rescuePower: null,
    decided: false,
  );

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

  /// Whether every letter of a reading is decided, so that what a reading
  /// shows is what was scanned, mark for mark.
  ///
  /// What cannot be read is not tried: a word does not begin with a sakin
  /// letter, nor is a letter doubled without a vowel. What the scan takes
  /// for granted is written: a sukun on a sakin consonant, the vowel a long
  /// vowel gives the letter before it, a hamza on the alif that opens a
  /// word before a moving letter. Only a long vowel, a hamzat al-wasl and
  /// the lam of the article before a doubled letter stay bare.
  final bool decided;

  /// A word-initial alif typed bare may stand for a hamza (اصبح for أصبح).
  /// A word known to begin with a hamzat al-wasl keeps it; a word that fits
  /// no pattern of the wasl (see [waslOf]) is read with a hamza only; for
  /// one that may be either, both readings are tried and the meter decides,
  /// the hamza reading costing at most this against the most probable one
  /// (in nats). Null: only what the probabilities allow.
  final double? bareAlifCost;

  /// The same for the alif that follows the article (الانام for الأنام),
  /// where the other reading is a long vowel; the lam is then sakin.
  /// Negative: the hamza is the first reading, and the other costs that
  /// much, for no noun begins with a long alif.
  final double? articleAlifCost;

  /// When no reading within reach scans, the search is run once more, wider:
  /// on flattened probabilities (each raised to this power, and the rows
  /// made to sum to 1 again), with [rescueGroups] groups a letter, so that a
  /// mark the diacritizer was sure against can still be read, and
  /// [rescueCap] readings a half. What that pass finds is never more than
  /// [GuidedConfidence.likely]. Null: there is no second pass.
  final double? rescuePower;

  /// How many [TashkeelGroup]s each letter keeps in the second pass.
  final int rescueGroups;

  /// The most readings of each half the second pass enumerates: what
  /// bounds its time. As many as the first pass: with three times as many
  /// it found more meters, but too many of the new ones were wrong, and a
  /// wrong meter misleads where none sends the user to mark the verse.
  final int rescueCap;

  /// A word-final ya the user did not mark may be a long vowel or stand for
  /// an alif maqsura (علي for على), whatever the probabilities say: the
  /// sakin reading costs at most this. Null: only what the probabilities
  /// allow.
  final double? finalYaCost;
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
    required this.sadrSymbols,
    required this.ajuzSymbols,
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

  /// How each half was scanned in this meter: "/" for a moving letter, "0"
  /// for a sakin one. What the engine makes of [sadr] and [ajuz] as they
  /// are written: nothing is scanned that is not shown.
  final String sadrSymbols;
  final String ajuzSymbols;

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
      other.sadrSymbols == sadrSymbols &&
      other.ajuzSymbols == ajuzSymbols &&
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
    this.secondPass = false,
  }) : meters = List.unmodifiable(meters);

  /// Whether the first pass found no reading that scans, and this is what
  /// the second, wider one made of the verse (see
  /// [GuidedSettings.rescuePower]). Its answer is never
  /// [GuidedConfidence.certain].
  final bool secondPass;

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
  /// two when [GuidedConfidence.likely] (one, if the verse scans in one
  /// only and the answer is the second pass's), nothing otherwise.
  List<GuidedMeter> get shortlist => switch (confidence) {
    GuidedConfidence.certain => meters.take(1).toList(),
    GuidedConfidence.likely => meters.take(2).toList(),
    GuidedConfidence.none => const [],
  };

  @override
  bool operator ==(Object other) {
    if (other is! GuidedResult ||
        other.confidence != confidence ||
        other.secondPass != secondPass ||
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
  int get hashCode => Object.hash(
    confidence,
    margin,
    readingsTried,
    secondPass,
    Object.hashAll(meters),
  );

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
  ///
  /// When nothing within reach scans, a second, wider pass is made (see
  /// [GuidedSettings.rescuePower]); it never changes what the first pass
  /// decided, and its answer is never [GuidedConfidence.certain].
  ///
  /// With [oneHalf], [sadrBase] is a half typed on its own (and [ajuzBase]
  /// empty): its readings may be the line of a single-line form, or a first
  /// or a second half of any other form, as [analyzeHalf] reads it.
  static GuidedResult analyze(
    String sadrBase,
    String ajuzBase,
    List<List<double>> probs, {
    GuidedSettings settings = GuidedSettings.standard,
    bool oneHalf = false,
  }) {
    if (oneHalf && ajuzBase.isNotEmpty) {
      throw ArgumentError.value(ajuzBase, 'ajuzBase', 'empty for one half');
    }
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

    GuidedResult run(List<List<double>> probs, GuidedSettings settings) {
      final search = _Search(settings);
      final sadr = _Half(sadrBase, probs.sublist(0, sadrBase.length), settings);
      if (single) {
        return search.single(sadr, oneHalf ? _Role.half : _Role.single);
      }
      final ajuz = _Half(
        ajuzBase,
        probs.sublist(sadrBase.length + 1, expected),
        settings,
      );
      return search.pair(sadr, ajuz);
    }

    final first = run(probs, settings);
    final power = settings.rescuePower;
    if (first.confidence != GuidedConfidence.none || power == null) {
      return first;
    }
    final flat = [
      for (final row in probs)
        () {
          final raised = [for (final p in row) math.pow(p, power).toDouble()];
          final sum = raised.fold(0.0, (a, b) => a + b);
          return sum > 0 ? [for (final p in raised) p / sum] : row;
        }(),
    ];
    final second = run(
      flat,
      GuidedSettings(
        groupsPerLetter: settings.rescueGroups,
        threshold: settings.threshold,
        cap: settings.rescueCap,
        candidates: settings.candidates,
        batch: settings.batch,
        alpha: settings.alpha,
        beta: settings.beta,
        certainMargin: settings.certainMargin,
        bareAlifCost: settings.bareAlifCost,
        articleAlifCost: settings.articleAlifCost,
        finalYaCost: settings.finalYaCost,
      ),
    );
    return GuidedResult._(
      meters: second.meters,
      confidence: second.meters.isEmpty
          ? GuidedConfidence.none
          : GuidedConfidence.likely,
      margin: second.margin,
      readingsTried: first.readingsTried + second.readingsTried,
      secondPass: true,
    );
  }
}

// ------------------------------------------------------------- readings ---

/// A mark a letter keeps, and what it costs against the best one.
class _Option {
  const _Option(this.cost, this.cls, [this.letter, this.bareBefore = false]);

  final double cost;
  final TashkeelClass cls;

  /// The letter the reading is written with, when it is not the one typed:
  /// أ or إ for a bare alif read as a hamza.
  final String? letter;

  /// The letter before this one is written with no mark: the lam of the
  /// article before a hamza.
  final bool bareBefore;
}

const _noMark = [_Option(0, TashkeelClass.none)];
const double _eps = 1e-12;

/// Common words that open with إِ, and with أُ, typed with a bare alif.
const Set<String> _kasraWords = {
  'ان', 'اني', 'انني', 'اننا', 'انك', 'انكم', 'انه', 'انها', 'انهم', 'انما', //
  'الى', 'الي', 'اليك', 'اليه', 'اليها', 'اليهم', 'الينا', 'اليكم', 'الا',
  'اذا', 'اذ', 'اما', 'اياك', 'اياه', 'ايمان', 'انسان', 'اله', 'الهي',
  'اخوان', 'اخوتي', 'احسان', 'اسلام', 'اذن',
};
const Set<String> _dammaWords = {
  'ام', 'امي', 'امه', 'امها', 'امك', 'امة', 'امتي', 'امم', 'اخت', 'اختي', //
  'اخته', 'اولئك', 'اولو', 'اولي', 'اولى', 'اخرى', 'انثى', 'اريد',
  'احب', 'احبك', 'اسد', 'افق', 'امور', 'اناس',
};

/// The words whose waw is written and not pronounced.
final RegExp _silentWaw = RegExp(
  r'^[أوفبكل]{0,3}(?:عمرو|أول(?:ئك(?:م|ما|ن)?|و|وا|ي|ى|ات|اء))$',
);

/// What a last-resort reading of the engine costs here: more than any
/// match.
const int _lastResortCost = 100;
const int _space = 0x20;
const int _alif = 0x0627;
const int _alifMadda = 0x0622;
const int _alifWasla = 0x0671;
const int _ya = 0x064A;

/// The pronouns a noun or a preposition may end in.
const String _suffix = '(?:ي|ك|ه|ها|هم|هما|هن|كم|كما|كن|نا)';

/// Words that begin with a hamzat al-wasl, as far as their letters tell:
/// the nouns ابن، اسم، امرؤ، اثنان and theirs, and the masdars انفعال،
/// افتعال and استفعال, with what follows them (انسجامها، ابتساما). A
/// verb is not among them: its letters are also those of the first person
/// of another (استغفر: اِسْتَغْفَرَ or أَسْتَغْفِرُ).
final RegExp _waslWord = RegExp(
  '^ا(?:بن(?:ة|ت)?$_suffix?|بن(?:ان|ين|تان|تين)|سم$_suffix?|سم(?:ان|ين)'
  '|مر[ؤأئ]$_suffix?|مر[أا]ة|مر[أا]ت$_suffix|ثن(?:ا|ي|ان|ين|تا|تي|تان|تين)'
  // The masdars انفعال، افتعال (its ta as it is, or د، ط) and استفعال
  // (استقامة for a hollow verb), with what a noun ends in.
  '|(?:ن[^ا][^ا]ا.|[^ا][تدط][^ا]ا.|ست[^ا][^ا]ا.|ست[^ا]ا.ة)'
  '(?:ا|ة|ات|$_suffix)?'
  r')$',
);

/// Words written with ال that are not, or may not be, the article with a
/// noun: إلا، إلى and its pronouns، إله، ألم، ألف، ألقى، ألفى، ألوان ...
final RegExp _notArticle = RegExp(
  '^ال(?:.|ي$_suffix|ه(?:ي|نا|ة)|ف(?:ا|ي|ى|يت)|ق(?:ى|ي|ت|يت|اب)'
  '|وان|حان|حاظ|فاظ|طاف|سن|سنة|يس|ست|سنا)\$',
);

/// What the alif at [j] of [word] (bare letters) may be besides what it is
/// written as.
enum AlifRole {
  /// Nothing else: a long vowel, or the hamzat al-wasl of a word known to
  /// begin with one.
  none,

  /// The first letter of a word that fits a pattern of the wasl without
  /// being known for one: a hamzat al-wasl or a hamza, the meter decides.
  initial,

  /// The first letter of a word that fits no pattern of the wasl: a hamza.
  hamza,

  /// The first letter after the article, of a noun that is not known to
  /// begin with a hamzat al-wasl: a hamza, most likely.
  afterArticle,
}

final RegExp _articleThenAlif = RegExp('(?:[وف]?[بك]?ال|[وف]?لل)ا');

AlifRole alifRole(String word, int j) {
  // An alif that ends its word is a long vowel.
  if (word.length - j < 2) return AlifRole.none;
  if (j == 0) {
    return switch (waslOf(word)) {
      Wasl.always => AlifRole.none,
      Wasl.maybe => AlifRole.initial,
      Wasl.never => AlifRole.hamza,
    };
  }
  final article = _articleThenAlif.matchAsPrefix(word);
  if (article != null && article.end - 1 == j) {
    // الِاسْم، الِابْن، الِانْتِظَار: the lam takes a kasra there.
    return _waslWord.hasMatch(word.substring(j))
        ? AlifRole.none
        : AlifRole.afterArticle;
  }
  return AlifRole.none;
}

/// Whether a word that opens with a bare alif begins with a hamzat al-wasl.
enum Wasl {
  /// It does: the article, a noun of the wasl, استفعل, a masdar.
  always,

  /// Its letters fit a verb of the wasl, and as well a word with a hamza
  /// (انزل: اِنْزِلْ or أَنْزَلَ).
  maybe,

  /// No pattern of the wasl fits it: its alif is a hamza typed without its
  /// hamza (اصبحت، انت، اذا).
  never,
}

/// What a past verb ends in, then the pronoun of its object.
const String _verbEnd =
    '(?:ت|تا|ا|وا|ن|نا|تم|تما|تن)?(?:ني|نا|ك|ه|ها|هم|هما|هن|كم|كما|كن)?';

/// The verbs of the wasl, as far as letters tell: the past and the
/// imperative of استفعل، انفعل، افتعل (its ta as it is, or د، ط after ز، ص، ض، ط),
/// افعوعل; افعلّ and افعللّ of the roots that have them, with their masdars;
/// and the imperative of the bare verb, اِفْعَلْ, with ي، ا، وا، ن or a
/// pronoun after it, or short of its weak last letter (ارمِ، ادعُ).
final RegExp _waslVerb = RegExp(
  '^ا(?:'
  // استفعل (اِسْتَغْفَرَ), which is spelled as أَسْتَغْفِرُ is; not أستاذ.
  'ست[^ا].+'
  '|ن.{3}$_verbEnd'
  '|.[تدط].{1,2}$_verbEnd'
  r'|(.)(.)و\2.'
  '$_verbEnd'
  '|(?:حمر|خضر|صفر|سود|بيض|زرق|سمر|شقر|غبر|عوج|زور|حول|عور|خضل|ربد)'
  '(?:$_verbEnd|ار|اد|اض|اق|اج|ال)'
  '|(?:طم[أا]ن|قشعر|شم[أا]ز|ضمحل|كفهر|دلهم|شر[أا]ب)$_verbEnd'
  '|طمئنان|قشعرار|شمئزاز|ضمحلال'
  '|.{3}(?:ي|ا|وا|ن|ني|نا|ه|ها|هم|هن)?'
  // The masdar of افتعل whose ta is doubled into its first letter, which
  // is spelled as a plural أفعال is (اتصال، ادعاء; أطلال، أدوار).
  '|[تدط][^ا]ا.(?:ا|ة|ات|$_suffix)?'
  '|(?:رم|دع|مش|سع|بق|جر|قض|بك|غز|عف|رض|تل|دن|حك|سق|هد|بغ|نه)'
  r')$',
);

/// Words of four letters and more that open with a hamza, though their
/// letters fit a verb of the wasl: pronouns and particles.
const Set<String> _hamzaWords = {
  'انتم', 'انتن', 'انتما', 'انها', 'انهم', 'انهن', 'انكم', 'اننا', 'انني', //
  'انما', 'ايها', 'اياك', 'اياه', 'اولئك', 'اليس', 'الست', 'اذن', 'ايضا',
};

/// Whether [word] (bare letters, the first an alif) begins with a hamzat
/// al-wasl, as far as its letters tell.
Wasl waslOf(String word) {
  if (startsWithWasl(word)) return Wasl.always;
  // Written with ال and not the article: إلا، إلى، ألقى ...
  if (word.codeUnitAt(1) == 0x0644) return Wasl.never;
  if (_hamzaWords.contains(word)) return Wasl.never;
  return _waslVerb.hasMatch(word) ? Wasl.maybe : Wasl.never;
}

/// Whether [word] (bare letters, the first an alif) is known to begin with
/// a hamzat al-wasl: the article, or one of the wasl nouns and verbs that
/// their letters give away. Any other word may begin with a hamzat al-qat'
/// typed without its hamza.
bool startsWithWasl(String word) {
  if (word.length >= 2 && word.codeUnitAt(1) == 0x0644) {
    return !_notArticle.hasMatch(word);
  }
  return _waslWord.hasMatch(word);
}

/// The readings of one half, most probable first.
class _Half {
  _Half(this.base, List<List<double>> rows, GuidedSettings settings)
    : _decided = settings.decided {
    for (var i = 0, start = 0; i < base.length; i++) {
      if (base.codeUnitAt(i) == _space) {
        start = i + 1;
        _wordStart.add(i);
        continue;
      }
      _wordStart.add(start);
    }
    for (var i = base.length - 1, end = base.length; i >= 0; i--) {
      if (base.codeUnitAt(i) == _space) end = i;
      _wordEnd.add(end);
    }
    final ends = _wordEnd.reversed.toList();
    _wordEnd
      ..clear()
      ..addAll(ends);
    for (var i = 0; i < base.length; i++) {
      final options = _spelling(
        i,
        rows,
        _options(i, rows[i], settings),
        settings,
      );
      choices.add(options);
      best.add(options.first);
      if (options.length > 1) open.add(i);
    }
    _heap.add(_State(0, Uint8List(open.length), -1));
  }

  final String base;
  final bool _decided;
  final List<List<_Option>> choices = [];
  final List<_Option> best = [];

  /// For each character, where its word starts, and where it ends
  /// (exclusive).
  final List<int> _wordStart = [];
  final List<int> _wordEnd = [];

  /// The hamza a word-initial alif is written with when it is read as one.
  final Map<int, _Option> _hamza = {};

  /// The characters that have more than one option.
  final List<int> open = [];

  /// The word-final ya's that are written as an alif maqsura when they are
  /// read sakin after a fatha against the probabilities (علي for على، الي
  /// for إلى): a long vowel, that gives way before a sakin letter, where a
  /// sakin ya would not.
  final Set<int> _maqsura = {};

  /// The log-probability of the most probable reading.
  double baseLogP = 0;

  final _Heap<_State> _heap = _Heap(_State.compare);

  /// The groups a character keeps: its most probable ones, each written
  /// with its most probable class.
  List<_Option> _options(int i, List<double> p, GuidedSettings settings) {
    final unit = base.codeUnitAt(i);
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
    int byMass(int a, int b) {
      final order = mass[b].compareTo(mass[a]);
      return order != 0 ? order : rep[b].marks.compareTo(rep[a].marks);
    }

    var ranked = [for (var g = 0; g < groups; g++) g]..sort(byMass);
    if (_decided) {
      // What cannot be read here is left out, unless nothing else has any
      // probability: a mark the user typed is kept whatever it is.
      final possible = [
        for (final g in ranked)
          if (mass[g] > 0 && _canBe(i, TashkeelGroup.values[g])) g,
      ];
      if (possible.isNotEmpty) ranked = possible;
    }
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

  /// Whether the letter at [i] can be read with a mark of [group].
  ///
  /// A word does not begin with a sakin or a doubled letter (an alif that
  /// opens a word is a hamzat al-wasl or a hamza, and is seen to on its
  /// own), and a doubled letter has a vowel.
  bool _canBe(int i, TashkeelGroup group) {
    if (group == TashkeelGroup.shadda) return false;
    if (i != _wordStart[i]) return true;
    final unit = base.codeUnitAt(i);
    if (unit == _alif || unit == _alifMadda || unit == _alifWasla) return true;
    // بْنُ: ابن between two names, written without its alif.
    if (_wordEnd[i] - i == 2 && base.startsWith('بن', i)) return true;
    return group == TashkeelGroup.moving;
  }

  /// [options], with the readings an ambiguous spelling of the character at
  /// [i] allows. Only where the probabilities leave room for a letter with
  /// no mark: a mark the user typed makes its row certain, and is kept.
  List<_Option> _spelling(
    int i,
    List<List<double>> rows,
    List<_Option> options,
    GuidedSettings settings,
  ) {
    final unit = base.codeUnitAt(i);
    if (unit != _alif && unit != _ya) return options;
    final p = rows[i];
    if (_sakinMass(p) <= 0) return options;
    final start = i == 0 ? 0 : base.lastIndexOf(' ', i) + 1;
    final space = base.indexOf(' ', i);
    final end = space < 0 ? base.length : space;
    if (end - start < 2) return options;

    if (unit == _alif) {
      final role = alifRole(base.substring(start, end), i - start);
      // The vowel of the hamza. What the probabilities say of a bare alif
      // is the vowel of a hamzat al-wasl, not of a hamza: a fatha, but for
      // the common words that open with إِ or أُ. (The scan is the same.)
      final stem = base.substring(i, end);
      final vowel = _kasraWords.contains(stem)
          ? TashkeelClass.kasra
          : _dammaWords.contains(stem)
          ? TashkeelClass.damma
          : TashkeelClass.fatha;
      final letter = vowel == TashkeelClass.kasra
          ? ch.alifHamzaBelow
          : ch.alifHamzaAbove;
      // What the alif that opens a word is written as when it is read as a
      // hamza: before a moving letter it is one whatever the word.
      // (Not where letters are kept as typed.)
      if (i == start && settings.bareAlifCost != null) {
        _hamza[i] = _Option(0, vowel, letter);
      }
      final lam = role == AlifRole.afterArticle;
      final cost = switch (role) {
        AlifRole.none => null,
        AlifRole.initial || AlifRole.hamza => settings.bareAlifCost,
        AlifRole.afterArticle => settings.articleAlifCost,
      };
      // A word known to begin with a hamzat al-wasl: its alif is bare.
      if (_decided &&
          i == start &&
          settings.bareAlifCost != null &&
          role == AlifRole.none) {
        return _noMark;
      }
      if (cost == null) return options;
      // No pattern of the wasl fits the word: a hamza, and nothing else.
      if (role == AlifRole.hamza && _decided) return [_hamza[i]!];
      // After the article the lam is sakin, whatever it was given; not if
      // the user marked it.
      if (lam && _sakinMass(rows[i - 1]) <= 0) return options;
      return _within(
        options,
        (o) => o.cls.group == TashkeelGroup.moving,
        cost,
        _Option(0, vowel, letter, lam),
      );
    }

    final yaCost = settings.finalYaCost;
    if (yaCost == null || unit != _ya || i != end - 1) return options;
    // Where the probabilities themselves say sakin, the ya stays a ya
    // (يَدَيْ); where the sakin reading is the other one, it is that of an
    // alif maqsura.
    if (end - start >= 3 && options.first.cls.group != TashkeelGroup.sakin) {
      _maqsura.add(i);
    }
    return _within(
      options,
      (o) => o.cls.group == TashkeelGroup.sakin,
      yaCost,
      const _Option(0, TashkeelClass.none),
      keep: true,
    );
  }

  static double _sakinMass(List<double> p) =>
      p[TashkeelClass.none.index] + p[TashkeelClass.sukun.index];

  /// [options] with the reading [wanted] at no more than [cost]: in place
  /// of the option [isIt] finds, at its cost if that is less, or added. With
  /// [keep], an option that is already there is only made cheaper. In order
  /// of cost; equal costs keep their order.
  ///
  /// A negative [cost] makes [wanted] the first reading, and every other
  /// one cost that much more.
  static List<_Option> _within(
    List<_Option> options,
    bool Function(_Option) isIt,
    double cost,
    _Option wanted, {
    bool keep = false,
  }) {
    final at = options.indexWhere(isIt);
    final old = at >= 0 ? options[at] : null;
    if (old != null && keep && old.cost <= cost) return options;
    final shown = old != null && keep ? old : wanted;
    final rest = [
      for (var n = 0; n < options.length; n++)
        if (n != at) options[n],
    ];
    _Option priced(_Option o, double cost) =>
        _Option(cost, o.cls, o.letter, o.bareBefore);
    if (cost < 0) {
      return [priced(shown, 0), for (final o in rest) priced(o, o.cost - cost)];
    }
    final added = priced(
      shown,
      old != null && old.cost < cost ? old.cost : cost,
    );
    // The first option stays first: it is the reading the probabilities
    // chose.
    var n = at == 0 ? 0 : 1;
    while (n > 0 && n < rest.length && rest[n].cost <= added.cost) {
      n++;
    }
    rest.insert(n > rest.length ? rest.length : n, added);
    return rest;
  }

  /// The next most probable reading, or null when there is none.
  ///
  /// Every combination of options comes out once, in order of its total
  /// cost: a state raises the option of the position it last raised, or
  /// raises a later position from its first option to its second.
  _Reading? next() {
    if (_heap.isEmpty) return null;
    final s = _heap.removeFirst();
    final classes = List<_Option>.of(best);
    for (var n = 0; n < open.length; n++) {
      classes[open[n]] = choices[open[n]][s.state[n]];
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

  String _write(List<_Option> picked) {
    final text = StringBuffer();
    for (var i = 0; i < base.length; i++) {
      if (!ch.isArabicLetter(base.codeUnitAt(i))) {
        text.writeCharCode(base.codeUnitAt(i));
        continue;
      }
      final (letter, marks) = _written(i, picked);
      text
        ..write(letter)
        ..write(marks);
    }
    return text.toString();
  }

  /// The letter at [i] and its marks, as the reading [picked] writes them.
  (String, String) _written(int i, List<_Option> picked) {
    final o = picked[i];
    final start = _wordStart[i];
    final end = _wordEnd[i];
    final typed = o.letter ?? base[i];
    final sakin = o.cls.group == TashkeelGroup.sakin;

    // The lam of the article before an alif read as a hamza is sakin.
    if (i + 1 < end && picked[i + 1].bareBefore) {
      return (typed, _decided ? ch.sukun : '');
    }
    // A final ya read sakin after a fatha, against the probabilities: an
    // alif maqsura.
    if (o.letter == null &&
        sakin &&
        _maqsura.contains(i) &&
        (picked[i - 1].cls == TashkeelClass.fatha ||
            picked[i - 1].cls == TashkeelClass.shaddaFatha)) {
      return (ch.alifMaqsura, '');
    }
    if (!_decided || !sakin) return (typed, o.cls.marks);

    // From here on the letter is sakin, or takes its vowel from the long
    // vowel after it: what the engine would take for granted is written.
    String letterAt(int j) => picked[j].letter ?? base[j];
    bool isSakin(int j) => picked[j].cls.group == TashkeelGroup.sakin;
    bool longAlif(int j) =>
        j < end &&
        isSakin(j) &&
        (letterAt(j) == ch.alif || letterAt(j) == ch.alifMaqsura);
    // A sakin waw or ya that only lengthens: not before a long alif or a
    // ta marbuta, where it is a consonant.
    bool lengthens(int j) =>
        j < end &&
        isSakin(j) &&
        (letterAt(j) == 'و' || letterAt(j) == 'ي') &&
        !longAlif(j + 1) &&
        !(j + 1 < end && letterAt(j + 1) == ch.taMarbuta);

    if (typed == ch.alif || typed == ch.alifWasla) {
      final hamza = _hamza[i];
      if (i == start && end - start >= 2) {
        // A hamzat al-wasl leans on a sakin letter (as it is written: a
        // letter may take its vowel from the long vowel after it), a
        // doubled one, or the bare lam of the article; before a moving
        // letter the alif that opens a word is a hamza.
        final next = picked[i + 1].cls.group;
        final (nextLetter, nextMarks) = _written(i + 1, picked);
        final leans = switch (next) {
          TashkeelGroup.sakin =>
            nextMarks == ch.sukun || (nextMarks.isEmpty && nextLetter == 'ل'),
          TashkeelGroup.shadda ||
          TashkeelGroup.shaddaMoving ||
          TashkeelGroup.shaddaTanween => true,
          TashkeelGroup.moving || TashkeelGroup.tanween => false,
        };
        // Where letters are kept as typed, the alif takes the fatha the
        // engine reads it with.
        if (!leans) {
          return hamza == null
              ? (typed, ch.fatha)
              : (hamza.letter!, hamza.cls.marks);
        }
      }
      return (typed, '');
    }
    if (typed == ch.alifMadda || typed == ch.alifMaqsura) return (typed, '');
    // The first letter of a word is sakin only if the user said so, or in
    // بْن.
    if (i == start) {
      final bin = end - start == 2 && base.startsWith('بن', start);
      return (typed, bin ? ch.sukun : o.cls.marks);
    }
    // A letter that is written and not pronounced stays bare, for the
    // engine to know it: the waw of عمرو and of أولئك، أولو.
    if (typed == 'و' && _silentWaw.hasMatch(base.substring(start, end))) {
      final word = base.substring(start, end);
      if (word.endsWith('عمرو')
          ? i == end - 1
          : i == start + word.indexOf('أو') + 1) {
        return (typed, '');
      }
    }

    final previous = picked[i - 1].cls;
    if (longAlif(i + 1)) {
      // قَالُوا: the waw of the plural and its silent alif.
      final plural =
          typed == 'و' &&
          i + 2 == end &&
          letterAt(i + 1) == ch.alif &&
          (previous == TashkeelClass.damma ||
              previous == TashkeelClass.shaddaDamma);
      return (typed, plural ? '' : ch.fatha);
    }
    if (i + 1 < end && letterAt(i + 1) == ch.taMarbuta) {
      return (typed, ch.fatha);
    }
    if (typed == 'و' || typed == 'ي') {
      final own = typed == 'و'
          ? (previous == TashkeelClass.damma ||
                previous == TashkeelClass.shaddaDamma)
          : (previous == TashkeelClass.kasra ||
                previous == TashkeelClass.shaddaKasra);
      // After its own vowel, or after a letter it gives that vowel to.
      final gives =
          previous.group == TashkeelGroup.sakin &&
          i - 1 > start &&
          ch.isArabicLetter(base.codeUnitAt(i - 1)) &&
          !'اٱآىوي'.contains(letterAt(i - 1));
      return (typed, own || gives ? '' : ch.sukun);
    }
    if (lengthens(i + 1)) {
      return (typed, letterAt(i + 1) == 'و' ? ch.damma : ch.kasra);
    }
    // The lam of the article before a doubled letter is not pronounced.
    if (typed == 'ل' && i + 1 < end) {
      final next = picked[i + 1].cls.group;
      if (next == TashkeelGroup.shadda ||
          next == TashkeelGroup.shaddaMoving ||
          next == TashkeelGroup.shaddaTanween) {
        return (typed, '');
      }
    }
    return (typed, ch.sukun);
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

  /// What the half fits, by pairing key, with the scansion that fits at
  /// that cost; set once the engine has seen it.
  late final Map<String, (int, String)> keys;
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

/// What a half is read as: a first half, a second half, the line of a
/// single-line form, or a half typed on its own (any of the three).
enum _Role { sadr, ajuz, single, half }

/// A match of a candidate: a form of a meter and its cost.
class _Match {
  const _Match(
    this.patterns,
    this.cost,
    this.isMusarra,
    this.sadrSymbols,
    this.ajuzSymbols,
  );

  /// The scansion of each half that fits (the second empty for a single
  /// line).
  final String sadrSymbols;
  final String ajuzSymbols;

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
  ///
  /// A half on its own ([_Role.half]) is read as a first half ("A:form:group",
  /// written as a first half) and, written as a second half, as a second
  /// half and as a single line.
  Map<String, (int, String)> halfKeys(
    String text,
    _Role role, {
    HalfPosition? position,
  }) {
    if (role == _Role.half) {
      final keys = <String, (int, String)>{};
      for (final (from, prefix) in [
        (halfKeys(text, _Role.sadr), 'G:'),
        (halfKeys(text, _Role.ajuz), 'D:'),
        // The line of a مشطور ends at the rhyme, as a second half does.
        (halfKeys(text, _Role.single, position: HalfPosition.ajuz), 'S:'),
      ]) {
        for (final MapEntry(:key, :value) in from.entries) {
          // The ajuz keys come twice, by group and by ضرب: the ضرب will do.
          if (!key.startsWith(prefix)) continue;
          keys[prefix == 'G:' ? 'A${key.substring(1)}' : key] = value;
        }
      }
      return keys;
    }
    final index = PatternIndex.instance;
    final half = _writer.convertHalf(
      text,
      position:
          position ??
          (role == _Role.ajuz ? HalfPosition.ajuz : HalfPosition.sadr),
    );
    final keys = <String, (int, String)>{};
    if (half.units.isEmpty) return keys;
    final seen = <String>{};
    for (final reading in half.readings(max: maxReadingsTried)) {
      final symbols = reading.symbols;
      if (!seen.add(symbols)) continue;
      // A reading that needs a last resort (a hamza the user wrote, dropped
      // as a hamzat al-wasl) comes after every one that does not, as in the
      // engine.
      final resort = reading.fallbacks * _lastResortCost;
      void add(String key, int cost) {
        final old = keys[key];
        if (old == null || cost + resort < old.$1) {
          keys[key] = (cost + resort, symbols);
        }
      }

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
        case _Role.half:
          throw StateError('read above');
      }
    }
    return keys;
  }

  static FormPatterns _form(String key) =>
      PatternIndex.instance.forms[int.parse(key.split(':')[1])];

  /// The matches of a pair of halves. As in the engine, a تصريع match is
  /// dropped for a form the pair already fits regularly.
  List<_Match> _pairMatches(
    Map<String, (int, String)> s,
    Map<String, (int, String)> a,
  ) {
    final regular = <_Match>[];
    final musarra = <_Match>[];
    for (final MapEntry(:key, value: (cost, symbols)) in s.entries) {
      final other = a[key];
      if (other == null) continue;
      final match = _Match(
        _form(key),
        cost + other.$1,
        key.startsWith('D'),
        symbols,
        other.$2,
      );
      (match.isMusarra ? musarra : regular).add(match);
    }
    final forms = {for (final m in regular) m.patterns.formId};
    return [
      ...regular,
      ...musarra.where((m) => !forms.contains(m.patterns.formId)),
    ];
  }

  GuidedResult single(_Half half, _Role role) {
    final lister = _Lister(half, settings.cap);
    final found = <_Candidate>[];
    while (!lister.done && found.length < settings.candidates) {
      final start = lister.items.length;
      final batch = lister.take(settings.batch);
      for (var n = 0; n < batch.length; n++) {
        final reading = batch[n];
        final keys = halfKeys(reading.text, role);
        if (keys.isEmpty || found.length >= settings.candidates) continue;
        found.add(
          _Candidate(reading.logP, reading.text, '', start + n, [
            for (final MapEntry(:key, value: (cost, symbols)) in keys.entries)
              _Match(_form(key), cost, false, symbols, ''),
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
          sadrSymbols: s.match.sadrSymbols,
          ajuzSymbols: s.match.ajuzSymbols,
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
