/// Builds what the meters screens show from the engine's meter tables. The
/// app keeps no table of its own.
library;

import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/prosody_words.dart';
import '../../core/strings.dart';
import 'meter_mnemonics.dart';
import 'meter_models.dart';

/// The sixteen meters, in the traditional order.
final metersProvider = Provider<List<MeterView>>(
  (ref) => [for (final meter in engine.meters) MeterMapper.map(meter)],
);

abstract final class MeterMapper {
  static MeterView map(engine.Meter meter) {
    final forms = [for (final form in meter.forms) _form(form)];
    return MeterView(
      number: meter.number,
      name: meter.name,
      feet: forms.first.feet,
      mnemonic: meterMnemonics[meter.number],
      forms: forms,
    );
  }

  static FormView _form(engine.MeterForm form) {
    final last = form.isSingleLine ? form.finals.first : form.aruds.first.arud;
    final hashw = <FootOptionsView>[];
    final seen = <String>{};
    for (final slot in form.hashw) {
      // The same foot with the same choices is shown once.
      if (seen.add('${slot.foot.name}/${slot.keys.join('/')}')) {
        hashw.add(
          FootOptionsView(foot: slot.foot.name, variants: _variants(slot)),
        );
      }
    }
    final feet = [for (final slot in form.hashw) slot.foot, last.foot];
    return FormView(
      name: form.name,
      feet: [for (final foot in feet) foot.name].join(' '),
      footCells: [
        for (final foot in feet)
          (name: foot.name, symbols: foot.variant(engine.salimKey).symbols),
      ],
      isSingleLine: form.isSingleLine,
      hashw: hashw,
      aruds: form.isSingleLine
          ? [
              ArudView(
                title: '',
                state: '',
                variants: const [],
                durub: _durub(form.finals),
              ),
            ]
          : [
              for (final (index, group) in form.aruds.indexed)
                ArudView(
                  title: _ordinal(Strings.arudOrdinals, index),
                  state: _state(group.arud, feminine: true),
                  variants: _variants(group.arud),
                  durub: _durub(group.durub),
                ),
            ],
    );
  }

  static List<DarbView> _durub(List<engine.Slot> slots) => [
    for (final (index, slot) in slots.indexed)
      DarbView(
        title: _ordinal(Strings.darbOrdinals, index),
        state: _state(slot, feminine: false),
        variants: _variants(slot),
      ),
  ];

  /// What an عروض ([feminine]) or a ضرب is called, by the shapes it may
  /// take: مقبوضة, or صحيحة أو مخبونة when it has a choice.
  static String _state(engine.Slot slot, {required bool feminine}) => [
    for (final variant in slot.variants)
      footState(variant.changes, feminine: feminine),
  ].join(' ${Strings.or} ');

  static List<VariantView> _variants(engine.Slot slot) => [
    for (final variant in slot.variants)
      VariantView(
        name: variant.name,
        symbols: variant.symbols,
        changes: variant.isSalim
            ? Strings.unchanged
            : variant.changeNames.join(Strings.changeSeparator),
      ),
  ];

  static String _ordinal(List<String> names, int index) =>
      index < names.length ? names[index] : '${names.last} +';
}
