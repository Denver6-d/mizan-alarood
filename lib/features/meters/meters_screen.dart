import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/page_scroll.dart';
import '../../core/widgets/search_field.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/system_inset_strip.dart';
import '../../core/widgets/texts.dart';
import 'meter_mapper.dart';
import 'meter_models.dart';

/// The meters poets use most, by their traditional number, in the order the
/// list shows them: الطويل، الكامل، البسيط، الوافر، الخفيف، الرجز، الرمل،
/// المتقارب.
const List<int> mostUsedMeterNumbers = [1, 5, 3, 4, 11, 7, 8, 15];

/// البحور: the sixteen meters, the most used first.
class MetersScreen extends ConsumerStatefulWidget {
  const MetersScreen({super.key});

  static const Key searchField = Key('meters-search');
  static const Key mostUsedCard = Key('meters-most-used');
  static const Key othersCard = Key('meters-others');

  static Key rowKey(int number) => ValueKey('meter-$number');

  @override
  ConsumerState<MetersScreen> createState() => _MetersScreenState();
}

class _MetersScreenState extends ConsumerState<MetersScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final meters = ref.watch(metersProvider);
    final found = [
      for (final meter in meters)
        if (meter.matches(_search.text)) meter,
    ];
    final mostUsed = [
      for (final number in mostUsedMeterNumbers)
        ...found.where((meter) => meter.number == number),
    ];
    final others = [
      for (final meter in found)
        if (!mostUsedMeterNumbers.contains(meter.number)) meter,
    ];
    final palette = context.palette;
    final typography = context.typography;

    Widget card(Key key, String title, List<MeterView> meters) => Section(
      title: title,
      child: RowsCard(
        key: key,
        rows: [
          for (final meter in meters)
            _MeterRow(
              key: MetersScreen.rowKey(meter.number),
              meter: meter,
              onTap: () => context.go(AppRoutes.meter(meter.number)),
            ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PageScroll(
          top: 0,
          children: [
            const PageHeader(title: Strings.metersTab),
            Text(
              Strings.metersIntro,
              style: typography.bodySmall.colored(palette.text2),
            ),
            const SizedBox(height: AppSpacing.x20),
            SearchField(
              key: MetersScreen.searchField,
              controller: _search,
              hint: Strings.metersSearch,
            ),
            if (mostUsed.isNotEmpty) ...[
              const SectionGap(),
              card(MetersScreen.mostUsedCard, Strings.mostUsedMeters, mostUsed),
            ],
            if (others.isNotEmpty) ...[
              const SectionGap(),
              card(MetersScreen.othersCard, Strings.otherMeters, others),
            ],
            if (found.isEmpty) ...[
              const SectionGap(),
              Text(
                Strings.noMeterFound,
                textAlign: TextAlign.center,
                style: typography.bodySmall.colored(palette.text2),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One meter: its name in a column of its own, its feet on one line, and
/// the way onward.
class _MeterRow extends StatelessWidget {
  const _MeterRow({super.key, required this.meter, required this.onTap});

  final MeterView meter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.listRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.card,
            vertical: AppSpacing.x4,
          ),
          child: Row(
            children: [
              SizedBox(
                width: AppSizes.meterName,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(meter.name, style: typography.body.semiBold),
                ),
              ),
              const SizedBox(width: AppSpacing.x12),
              Expanded(
                child: Text(
                  meter.feet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.label.colored(palette.text2),
                ),
              ),
              const SizedBox(width: AppSpacing.x8),
              // The arrow points onward: to the left in Arabic.
              Icon(
                Icons.chevron_right_outlined,
                size: AppSizes.smallIcon,
                color: palette.text3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One meter: its mnemonic, the feet of a half, its عروض and أضرب, and what
/// each foot of the حشو may become. Everything but the mnemonic is the
/// engine's own table.
class MeterDetailScreen extends ConsumerStatefulWidget {
  const MeterDetailScreen({super.key, required this.number});

  static const Key mnemonicCard = Key('mnemonic');
  static const Key mnemonicSadr = Key('mnemonic-sadr');
  static const Key mnemonicAjuz = Key('mnemonic-ajuz');
  static const Key feetCard = Key('meter-feet');
  static const Key arudCard = Key('meter-arud');
  static const Key hashwCard = Key('meter-hashw');

  /// The traditional number of the meter.
  final int number;

  @override
  ConsumerState<MeterDetailScreen> createState() => _MeterDetailScreenState();
}

class _MeterDetailScreenState extends ConsumerState<MeterDetailScreen> {
  /// The form being shown, by its place among the forms of the meter.
  int _form = 0;

  @override
  Widget build(BuildContext context) {
    final meter = ref
        .watch(metersProvider)
        .where((meter) => meter.number == widget.number)
        .firstOrNull;
    final palette = context.palette;
    final typography = context.typography;
    if (meter == null) {
      return Scaffold(
        appBar: const AppTopBar(title: Strings.metersTab),
        bottomNavigationBar: const SystemInsetStrip(),
        body: Center(
          child: Text(
            Strings.unknownMeter,
            style: typography.body.colored(palette.text2),
          ),
        ),
      );
    }

    final mnemonic = meter.mnemonic;
    final form = meter.forms[_form.clamp(0, meter.forms.length - 1)];
    return Scaffold(
      appBar: AppTopBar(title: '${Strings.meterPrefix} ${meter.name}'),
      // Inside البحور the bottom bar keeps the inset and this takes no room;
      // it is there for a page opened on its own.
      bottomNavigationBar: const SystemInsetStrip(),
      body: PageScroll(
        children: [
          if (mnemonic != null) ...[
            AppCard(
              key: MeterDetailScreen.mnemonicCard,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.card,
                vertical: AppSpacing.verseCard,
              ),
              child: Column(
                children: [
                  Text(
                    mnemonic.sadr,
                    key: MeterDetailScreen.mnemonicSadr,
                    textAlign: TextAlign.center,
                    style: typography.mnemonic,
                  ),
                  Text(
                    mnemonic.ajuz,
                    key: MeterDetailScreen.mnemonicAjuz,
                    textAlign: TextAlign.center,
                    style: typography.mnemonic,
                  ),
                  const SizedBox(height: AppSpacing.x8),
                  Text(
                    Strings.mnemonicCaption,
                    textAlign: TextAlign.center,
                    style: typography.caption.colored(palette.text2),
                  ),
                ],
              ),
            ),
            const SectionGap(),
          ],
          // A meter with one form has nothing to choose.
          if (meter.forms.length > 1) ...[
            Semantics(
              label: Strings.meterForm,
              container: true,
              child: SegmentedControl<int>(
                segments: [
                  for (final (index, form) in meter.forms.indexed)
                    (index, form.name),
                ],
                selected: _form,
                onChanged: (index) => setState(() => _form = index),
              ),
            ),
            const SectionGap(),
          ],
          Section(
            title: Strings.feetPerHalf,
            child: _FeetCard(key: MeterDetailScreen.feetCard, form: form),
          ),
          const SectionGap(),
          Section(
            title: Strings.arudAndDarb,
            child: _ArudCard(key: MeterDetailScreen.arudCard, form: form),
          ),
          const SectionGap(),
          Section(
            title: Strings.hashwAllowed,
            child: RowsCard(
              key: MeterDetailScreen.hashwCard,
              rows: [for (final foot in form.hashw) _HashwRow(foot: foot)],
            ),
          ),
        ],
      ),
    );
  }
}

/// The feet of one half, side by side: the name of each and its symbols.
class _FeetCard extends StatelessWidget {
  const _FeetCard({super.key, required this.form});

  final FormView form;

  @override
  Widget build(BuildContext context) {
    Widget fitted(Widget child) =>
        FittedBox(fit: BoxFit.scaleDown, child: child);
    return AppCard(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, foot) in form.footCells.indexed) ...[
              if (index > 0) const CardVerticalDivider(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.cellVertical,
                    horizontal: AppSpacing.cellHorizontal,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      fitted(
                        Text(
                          foot.name,
                          style: context.typography.bodySmall.semiBold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x4),
                      fitted(MonoText(foot.symbols)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The shapes a foot may take in one place: each by its name and symbols.
class _Shapes extends StatelessWidget {
  const _Shapes({required this.variants});

  final List<VariantView> variants;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerEnd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final variant in variants)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(variant.name, style: context.typography.bodySmall),
                const SizedBox(width: AppSpacing.x12),
                MonoText(variant.symbols),
              ],
            ),
        ],
      ),
    );
  }
}

/// Each عروض as a heading row, followed by the أضرب that go with it.
class _ArudCard extends StatelessWidget {
  const _ArudCard({super.key, required this.form});

  final FormView form;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;

    Widget row({
      required String title,
      required List<VariantView> variants,
      required bool heading,
    }) => ColoredBox(
      color: heading ? palette.surface2 : palette.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.listRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.card,
            vertical: AppSpacing.x8,
          ),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  title,
                  style: heading
                      ? typography.bodySmall.semiBold
                      : typography.bodySmall,
                ),
              ),
              if (variants.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.x12),
                Expanded(
                  flex: 4,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _Shapes(variants: variants),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return RowsCard(
      rows: [
        for (final arud in form.aruds) ...[
          row(
            title: arud.title.isEmpty
                ? Strings.singleLine
                : '${arud.title}${Strings.dot}${arud.state}',
            variants: arud.variants,
            heading: true,
          ),
          for (final darb in arud.durub)
            row(
              title: '${darb.title}${Strings.dot}${darb.state}',
              variants: darb.variants,
              heading: false,
            ),
        ],
      ],
    );
  }
}

/// A foot of the حشو and, after the arrow, the shapes it may take there,
/// each change by its name.
class _HashwRow extends StatelessWidget {
  const _HashwRow({required this.foot});

  final FootOptionsView foot;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.listRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.card,
          vertical: AppSpacing.x12,
        ),
        child: Row(
          children: [
            SizedBox(
              width: AppSizes.meterName,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(foot.foot, style: typography.bodySmall.semiBold),
              ),
            ),
            const SizedBox(width: AppSpacing.x8),
            // The arrow points onward: to the left in Arabic.
            Icon(
              Icons.arrow_forward_outlined,
              size: AppSizes.statusIcon,
              color: palette.text3,
            ),
            const SizedBox(width: AppSpacing.x8),
            Expanded(
              child: Wrap(
                spacing: AppSpacing.x12,
                runSpacing: AppSpacing.x8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final variant in foot.variants)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(variant.name, style: typography.bodySmall),
                          const SizedBox(width: AppSpacing.x4),
                          // What is unchanged takes no color.
                          if (variant.changes == Strings.unchanged)
                            Text(
                              variant.changes,
                              style: typography.caption.colored(palette.text2),
                            )
                          else
                            ChangePill(variant.changes),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
