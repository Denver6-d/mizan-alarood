/// What the meters screens show. Plain data, built from the engine's tables
/// by the mapper in meter_mapper.dart.
library;

import 'meter_mnemonics.dart';

/// One shape a foot may take in some place of a meter.
class VariantView {
  const VariantView({
    required this.name,
    required this.symbols,
    required this.changes,
  });

  final String name;
  final String symbols;

  /// The names of the changes, joined; سالم for the unchanged foot.
  final String changes;
}

/// A foot of the حشو with the shapes it may take there.
class FootOptionsView {
  const FootOptionsView({required this.foot, required this.variants});

  /// The name of the base foot.
  final String foot;
  final List<VariantView> variants;
}

/// A ضرب: the shapes the last foot of the verse may take.
class DarbView {
  const DarbView({
    required this.title,
    required this.state,
    required this.variants,
  });

  /// الضرب الأول ...
  final String title;

  /// What the ضرب is called: صحيح، مقبوض، محذوف ...
  final String state;
  final List<VariantView> variants;
}

/// An عروض with the أضرب that go with it.
class ArudView {
  const ArudView({
    required this.title,
    required this.state,
    required this.variants,
    required this.durub,
  });

  /// العروض الأولى ...; empty in a single-line form, which has none apart
  /// from its ضرب.
  final String title;

  /// What the عروض is called: صحيحة، مقبوضة ...; empty in a single-line
  /// form.
  final String state;
  final List<VariantView> variants;
  final List<DarbView> durub;
}

/// One form of a meter.
class FormView {
  const FormView({
    required this.name,
    required this.feet,
    required this.footCells,
    required this.isSingleLine,
    required this.hashw,
    required this.aruds,
  });

  /// تام، مجزوء، مشطور or منهوك.
  final String name;

  /// The base feet of one half, in order.
  final String feet;

  /// The same feet one by one, each with the symbols of its unchanged shape.
  final List<({String name, String symbols})> footCells;

  final bool isSingleLine;

  /// The feet of the حشو, each once, with what is allowed in it.
  final List<FootOptionsView> hashw;

  final List<ArudView> aruds;
}

/// A meter with all its forms.
class MeterView {
  const MeterView({
    required this.number,
    required this.name,
    required this.feet,
    required this.mnemonic,
    required this.forms,
  });

  /// Its traditional number, 1 to 16.
  final int number;
  final String name;

  /// The base feet of one half of its fullest form.
  final String feet;

  final Mnemonic? mnemonic;
  final List<FormView> forms;

  /// Whether the meter answers a search for [query]: by a part of its name,
  /// or of a foot of any of its forms. Tashkeel and spaces do not count.
  bool matches(String query) {
    final wanted = _plain(query);
    if (wanted.isEmpty) return true;
    return _plain(name).contains(wanted) ||
        forms.any((form) => _plain(form.feet).contains(wanted));
  }

  /// [text] without marks, tatweel or spaces.
  static String _plain(String text) =>
      text.replaceAll(RegExp('[\\s\u0640\u064B-\u0655\u0670]'), '');
}
