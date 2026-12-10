import 'foot.dart';
import 'meter.dart';
import 'pattern_index.dart';

/// One shape a half of a verse can take in the meter tables: a form of a
/// meter, the feet that make it, and the symbols they add up to. Read only.
class MeterPattern {
  MeterPattern._(this._pattern);

  final HalfPattern _pattern;

  Meter get meter => _pattern.meter;
  MeterForm get form => _pattern.form;

  /// A number that identifies [form] among all forms of all meters, from 0
  /// up to [MeterPatterns.formCount] - 1, in the order of the tables.
  int get formId => _pattern.formId;

  /// The position of [form] among the forms of [meter].
  int get formIndex => _pattern.formIndex;

  /// Whether this is a first half, a second half or a single line.
  PatternRole get role => _pattern.role;

  /// The عروض group the pattern belongs to; -1 for a single line.
  int get group => _pattern.group;

  /// The ضرب within its group, or the last foot of a single line; -1 for a
  /// first half.
  int get entry => _pattern.entry;

  /// "/" for a moving letter, "0" for a sakin one.
  String get symbols => _pattern.symbols;

  /// The ranking cost of the feet: what their زحافات and علل cost.
  int get cost => _pattern.cost;

  /// The base feet, in order.
  List<Foot> get feet => [for (final f in _pattern.feet) f.foot];

  /// The shape each foot takes, in order.
  List<FootVariant> get variants => [for (final f in _pattern.feet) f.variant];

  @override
  String toString() =>
      '${meter.name} ${form.name} ${role.name} $group/$entry: $symbols';
}

/// The patterns of the sixteen meters, looked up by their symbols.
///
/// A half of a verse fits a form when its symbols are those of one of the
/// form's patterns. A first half must be an [arud] pattern, a second half a
/// [darb] pattern of the same form and group (or, in تصريع, the same ضرب as
/// the second half), and a single line a [single] pattern.
abstract final class MeterPatterns {
  static final Map<String, List<MeterPattern>> _arud = {};
  static final Map<String, List<MeterPattern>> _darb = {};
  static final Map<String, List<MeterPattern>> _single = {};

  /// The first halves (حشو + عروض) whose symbols are [symbols].
  static List<MeterPattern> arud(String symbols) =>
      _lookup(_arud, PatternIndex.instance.arud, symbols);

  /// The second halves (حشو + ضرب) whose symbols are [symbols].
  static List<MeterPattern> darb(String symbols) =>
      _lookup(_darb, PatternIndex.instance.darb, symbols);

  /// The lines of single-line forms (مشطور، منهوك) whose symbols are
  /// [symbols].
  static List<MeterPattern> single(String symbols) =>
      _lookup(_single, PatternIndex.instance.single, symbols);

  /// How many forms the tables have; [MeterPattern.formId] is below it.
  static int get formCount => PatternIndex.instance.forms.length;

  /// Only symbols that have patterns are kept, so the cache never holds
  /// more than the tables do.
  static List<MeterPattern> _lookup(
    Map<String, List<MeterPattern>> cache,
    Map<String, List<HalfPattern>> index,
    String symbols,
  ) {
    final patterns = index[symbols];
    if (patterns == null) return const [];
    return cache.putIfAbsent(
      symbols,
      () => List.unmodifiable([
        for (final pattern in patterns) MeterPattern._(pattern),
      ]),
    );
  }
}
