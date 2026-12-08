/// Builds what the meters screens show from the engine's meter tables. The
/// app keeps no table of its own.
library;

import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    return FormView(
      name: form.name,
      feet: [
        for (final slot in form.hashw) slot.foot.name,
        last.foot.name,
      ].join(' '),
      isSingleLine: form.isSingleLine,
      hashw: hashw,
      aruds: form.isSingleLine
          ? [
              ArudView(
                title: '',
                variants: const [],
                durub: _durub(form.finals),
              ),
            ]
          : [
              for (final (index, group) in form.aruds.indexed)
                ArudView(
                  title: _ordinal(Strings.arudOrdinals, index),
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
        variants: _variants(slot),
      ),
  ];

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
