import 'foot.dart';

/// A position in a half: a base foot and the variants allowed there.
class Slot {
  const Slot(this.foot, this.keys);

  final Foot foot;

  /// The allowed variants, by their table keys ("سالم", "خبن", "خبن+قطع").
  final List<String> keys;

  List<FootVariant> get variants => [for (final key in keys) foot.variant(key)];
}

/// An عروض with the أضرب the tables pair with it.
class ArudGroup {
  const ArudGroup(this.arud, this.durub);

  /// The last foot of the first half.
  final Slot arud;

  /// The last feet the second half may end in. One entry per ضرب.
  final List<Slot> durub;
}

/// One form of a meter: تام، مجزوء، مشطور، منهوك.
class MeterForm {
  const MeterForm(
    this.name, {
    required this.hashw,
    this.aruds = const [],
    this.finals = const [],
  });

  /// The Arabic name of the form.
  final String name;

  /// The feet of a half before its last foot.
  final List<Slot> hashw;

  /// The عروض/ضرب pairings of a form whose verse has two halves.
  final List<ArudGroup> aruds;

  /// The last feet of a single-line form, where the one line is both عروض
  /// and ضرب. One entry per ضرب.
  final List<Slot> finals;

  /// A form whose verse is a single line.
  bool get isSingleLine => finals.isNotEmpty;

  /// The number of أضرب of the form.
  int get darbCount => isSingleLine
      ? finals.length
      : aruds.fold(0, (count, group) => count + group.durub.length);
}

/// A meter (بحر) with its forms.
class Meter {
  const Meter(
    this.number,
    this.name, {
    required this.rank,
    required this.forms,
  });

  /// The traditional number of the meter in the circles of al-Khalil.
  final int number;

  /// The Arabic name of the meter.
  final String name;

  /// Position in the order that settles ties between candidates.
  final int rank;

  final List<MeterForm> forms;

  /// The number of أضرب of the meter.
  int get darbCount => forms.fold(0, (count, form) => count + form.darbCount);

  @override
  String toString() => name;
}
