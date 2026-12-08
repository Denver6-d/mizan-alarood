import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pill.dart';
import 'meter_mapper.dart';
import 'meter_models.dart';

/// البحور: the sixteen meters.
class MetersScreen extends ConsumerWidget {
  const MetersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meters = ref.watch(metersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(Strings.metersTab)),
      body: ContentList(
        children: [
          for (final meter in meters)
            _MeterTile(
              meter: meter,
              onTap: () => context.go(AppRoutes.meter(meter.number)),
            ),
        ],
      ),
    );
  }
}

class _MeterTile extends StatelessWidget {
  const _MeterTile({required this.meter, required this.onTap});

  final MeterView meter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('meter-${meter.number}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(meter.name, style: context.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(meter.feet, style: context.typography.verseSmall),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: context.palette.muted,
                // The arrow points onward: to the left in Arabic.
                textDirection: Directionality.of(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One meter: its mnemonic, its forms, and what each foot may become.
class MeterDetailScreen extends ConsumerWidget {
  const MeterDetailScreen({super.key, required this.number});

  static const Key mnemonicSadr = Key('mnemonic-sadr');
  static const Key mnemonicAjuz = Key('mnemonic-ajuz');

  /// The traditional number of the meter.
  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meter = ref
        .watch(metersProvider)
        .where((meter) => meter.number == number)
        .firstOrNull;
    if (meter == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text(Strings.unknownMeter)),
      );
    }
    final mnemonic = meter.mnemonic;
    return Scaffold(
      appBar: AppBar(title: Text(meter.name)),
      body: ContentList(
        children: [
          if (mnemonic != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Strings.mnemonic, style: context.typography.caption),
                    const SizedBox(height: AppSpacing.sm),
                    // Set as a verse: the first half at the start of the line,
                    // the second at its end.
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        mnemonic.sadr,
                        key: MeterDetailScreen.mnemonicSadr,
                        style: context.typography.verse,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        mnemonic.ajuz,
                        key: MeterDetailScreen.mnemonicAjuz,
                        style: context.typography.verse,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          for (final form in meter.forms) _FormCard(form: form),
        ],
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.form});

  final FormView form;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Pill(form.name),
                if (form.isSingleLine)
                  const Pill(Strings.singleLine, tone: PillTone.neutral),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(form.feet, style: context.typography.verseSmall),
            const Divider(height: AppSpacing.xl),
            Text(Strings.hashw, style: context.typography.sectionTitle),
            for (final options in form.hashw)
              _Variants(title: options.foot, variants: options.variants),
            for (final arud in form.aruds) ...[
              const Divider(height: AppSpacing.xl),
              if (arud.title.isNotEmpty) ...[
                Text(arud.title, style: context.typography.sectionTitle),
                _Variants(variants: arud.variants),
              ],
              for (final darb in arud.durub)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.lg,
                    top: AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(darb.title, style: context.typography.label),
                      _Variants(variants: darb.variants),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The shapes a foot may take in one place, one to a line.
class _Variants extends StatelessWidget {
  const _Variants({this.title, required this.variants});

  /// The base foot, when the lines need a heading.
  final String? title;
  final List<VariantView> variants;

  @override
  Widget build(BuildContext context) {
    final heading = title;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (heading != null) Text(heading, style: context.typography.caption),
          for (final variant in variants)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs / 2),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(variant.name, style: context.typography.foot),
                  SymbolsText(variant.symbols),
                  Pill(
                    variant.changes,
                    tone: variant.changes == Strings.unchanged
                        ? PillTone.neutral
                        : PillTone.warn,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
