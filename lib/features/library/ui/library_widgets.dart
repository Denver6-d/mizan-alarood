import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/arabic_text.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../data/arabic_search.dart';
import '../data/catalog.dart';
import '../library_providers.dart';

/// The letter a poet is shown by: the first of the name, the article
/// aside (المتنبي: م).
String poetLetter(String name) {
  final trimmed = name.trim();
  final word = trimmed.startsWith('ال') && trimmed.length > 2
      ? trimmed.substring(2)
      : trimmed;
  return word.isEmpty ? '' : String.fromCharCode(word.runes.first);
}

/// «ت ٣٥٤ هـ», or nothing when the year is not known.
String? diedLine(LibraryPoet poet) => poet.diedAh == null
    ? null
    : '${Strings.died} ${arabicNumber(poet.diedAh!)} ${Strings.hijri}';

const CountedNoun verseCount = CountedNoun(
  one: 'بيت واحد',
  two: 'بيتان',
  few: 'أبيات',
  many: 'بيتاً',
  hundreds: 'بيت',
);

const CountedNoun diwanCount = CountedNoun(
  one: 'ديوان واحد',
  two: 'ديوانان',
  few: 'دواوين',
  many: 'ديواناً',
  hundreds: 'ديوان',
);

const CountedNoun resultCount = CountedNoun(
  one: 'نتيجة واحدة',
  two: 'نتيجتان',
  few: 'نتائج',
  many: 'نتيجة',
  hundreds: 'نتيجة',
);

/// The square a poet's letter stands in.
class LetterTile extends StatelessWidget {
  const LetterTile({super.key, required this.letter, this.muted = false});

  final String letter;

  /// For a diwan not on the device.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ExcludeSemantics(
      child: Container(
        width: AppSizes.letterTile,
        height: AppSizes.letterTile,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: muted ? palette.surface2 : palette.primaryTint,
          borderRadius: BorderRadius.circular(AppRadii.tile),
        ),
        child: Text(
          letter,
          textScaler: TextScaler.noScaling,
          style: context.typography.letterTile.colored(
            muted ? palette.text2 : palette.primary,
          ),
        ),
      ),
    );
  }
}

/// «مع شرح»: the diwan has a commentary.
class CommentaryBadge extends StatelessWidget {
  const CommentaryBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.badge),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.primaryTint,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        Strings.withCommentary,
        maxLines: 1,
        style: context.typography.tabLabel.colored(palette.primary),
      ),
    );
  }
}

/// A row of the library: the poet's letter, the name, a line under it, and
/// what stands at its end.
class DiwanRow extends StatelessWidget {
  const DiwanRow({
    super.key,
    required this.letter,
    required this.name,
    required this.line,
    this.lineColor,
    this.muted = false,
    this.trailing = const [],
    this.onTap,
    this.onLongPress,
  });

  final String letter;
  final String name;
  final String line;
  final Color? lineColor;
  final bool muted;
  final List<Widget> trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.diwanRow),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.x12,
            AppSpacing.x8,
            AppSpacing.x16,
            AppSpacing.x8,
          ),
          child: Row(
            children: [
              LetterTile(letter: letter, muted: muted),
              const SizedBox(width: AppSpacing.x12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name, style: typography.body.semiBold),
                    Text(
                      line,
                      style: typography.caption.colored(
                        lineColor ?? palette.text2,
                      ),
                    ),
                  ],
                ),
              ),
              for (final w in trailing) ...[
                const SizedBox(width: AppSpacing.x8),
                w,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The arrow onward, at the end of a row.
class OnwardArrow extends StatelessWidget {
  const OnwardArrow({super.key});

  @override
  Widget build(BuildContext context) => Icon(
    Icons.chevron_right_outlined,
    size: AppSizes.smallIcon,
    color: context.palette.text3,
  );
}

/// The button at the end of a download: an arrow to start it; while it
/// runs, a ring of its progress with a square to stop it; after it failed,
/// a red arrow to try again.
class DownloadButton extends StatelessWidget {
  const DownloadButton({
    super.key,
    required this.state,
    required this.what,
    required this.onStart,
    required this.onCancel,
  });

  /// Null before the download.
  final DownloadState? state;

  /// What is downloaded, for the screen reader: «ديوان الشنفرى».
  final String what;
  final VoidCallback onStart;
  final VoidCallback onCancel;

  static const Key startKey = Key('download-start');
  static const Key stopKey = Key('download-stop');
  static const Key retryKey = Key('download-retry');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (
      Key key,
      String label,
      Widget icon,
      VoidCallback onTap,
    ) = switch (state) {
      DownloadRunning(:final share) => (
        stopKey,
        '${Strings.stopDownload}، ${arabicDigits((share * 100).floor())}٪',
        _ProgressRing(share: share),
        onCancel,
      ),
      DownloadFailed() => (
        retryKey,
        '${Strings.retryDownload} $what',
        Icon(
          Icons.refresh_outlined,
          size: AppSizes.icon,
          color: palette.danger,
        ),
        onStart,
      ),
      null => (
        startKey,
        '${Strings.downloadLabel} $what',
        Icon(
          Icons.download_outlined,
          size: AppSizes.icon,
          color: palette.primary,
        ),
        onStart,
      ),
    };
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        key: key,
        onTap: onTap,
        radius: AppSizes.iconButton / 2,
        child: SizedBox.square(
          dimension: AppSizes.iconButton,
          child: Center(child: icon),
        ),
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.share});

  final double share;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return CustomPaint(
      size: const Size.square(AppSizes.progressRing),
      painter: _RingPainter(
        share: share,
        track: palette.surface2,
        color: palette.primary,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.share,
    required this.track,
    required this.color,
  });

  final double share;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - AppSizes.progressStroke) / 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.progressStroke;
    canvas.drawCircle(center, radius, stroke..color = track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * share.clamp(0, 1),
      false,
      stroke
        ..color = color
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: AppSizes.stopSquare,
          height: AppSizes.stopSquare,
        ),
        const Radius.circular(AppRadii.handle),
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.share != share || old.track != track || old.color != color;
}

/// The line under a diwan being downloaded or whose download failed, or
/// [idle] otherwise; and its color.
(String, Color?) downloadLine(
  BuildContext context,
  DownloadState? state,
  String idle,
) => switch (state) {
  DownloadRunning(:final share) => (
    '${Strings.downloading} ${arabicDigits((share * 100).floor())}٪',
    null,
  ),
  DownloadFailed() => (Strings.downloadFailed, context.palette.danger),
  null => (idle, null),
};

/// Where a row stands in a card built row by row (a long list is built
/// lazily, so the card is drawn by its rows).
enum CardPlace { only, first, middle, last }

CardPlace cardPlace(int index, int count) => count == 1
    ? CardPlace.only
    : index == 0
    ? CardPlace.first
    : index == count - 1
    ? CardPlace.last
    : CardPlace.middle;

/// One row of a card that is drawn row by row: the surface, the border at
/// its sides, the rounded top of the first and bottom of the last, and the
/// line between two rows.
class CardSegment extends StatelessWidget {
  const CardSegment({super.key, required this.place, required this.child});

  final CardPlace place;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    const r = Radius.circular(AppRadii.card);
    final top = place == CardPlace.first || place == CardPlace.only;
    final bottom = place == CardPlace.last || place == CardPlace.only;
    final radius = BorderRadius.vertical(
      top: top ? r : Radius.zero,
      bottom: bottom ? r : Radius.zero,
    );
    return CustomPaint(
      foregroundPainter: _SegmentBorder(
        color: palette.border,
        top: top,
        bottom: bottom,
      ),
      child: Material(
        color: palette.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

class _SegmentBorder extends CustomPainter {
  const _SegmentBorder({
    required this.color,
    required this.top,
    required this.bottom,
  });

  final Color color;
  final bool top;
  final bool bottom;

  @override
  void paint(Canvas canvas, Size size) {
    const w = AppSizes.border;
    const h = w / 2;
    const r = AppRadii.card;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    final path = Path();
    // The sides, with the rounded corners where the card begins or ends;
    // a row that is not the first has the line between rows at its top.
    if (top) {
      path
        ..moveTo(h, size.height)
        ..lineTo(h, r)
        ..arcToPoint(const Offset(r, h), radius: const Radius.circular(r - h))
        ..lineTo(size.width - r, h)
        ..arcToPoint(
          Offset(size.width - h, r),
          radius: const Radius.circular(r - h),
        )
        ..lineTo(size.width - h, size.height);
    } else {
      path
        ..moveTo(0, h)
        ..lineTo(size.width, h)
        ..moveTo(h, 0)
        ..lineTo(h, size.height)
        ..moveTo(size.width - h, 0)
        ..lineTo(size.width - h, size.height);
    }
    if (bottom) {
      path
        ..moveTo(h, top ? size.height : 0)
        ..lineTo(h, size.height - r)
        ..arcToPoint(
          Offset(r, size.height - h),
          radius: const Radius.circular(r - h),
          clockwise: false,
        )
        ..lineTo(size.width - r, size.height - h)
        ..arcToPoint(
          Offset(size.width - h, size.height - r),
          radius: const Radius.circular(r - h),
          clockwise: false,
        )
        ..lineTo(size.width - h, top ? size.height : 0);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SegmentBorder old) =>
      old.color != color || old.top != top || old.bottom != bottom;
}

/// The two halves of a verse: stacked, the first at the start and the
/// second at the end; or, where [sideBySide], next to each other. A word
/// split across the halves with tatweel stays split, as written.
class VerseHalves extends StatelessWidget {
  const VerseHalves({
    super.key,
    required this.sadr,
    required this.ajuz,
    required this.style,
    this.sideBySide = false,
    this.marked,
  });

  final String sadr;
  final String ajuz;
  final TextStyle style;
  final bool sideBySide;

  /// What to mark in each half, where something is marked: the half cut
  /// into its marked stretches and the rest (see [SearchQuery.runs]). The
  /// text shown is that of the runs.
  final List<MarkedRun> Function(String half)? marked;

  /// The gap between the halves side by side.
  static const double gap = AppSpacing.x24;

  @override
  Widget build(BuildContext context) {
    Widget half(String text, TextAlign align) => marked == null
        ? Text(text, textAlign: align, style: style)
        : Text.rich(
            TextSpan(children: _spans(context, text)),
            textAlign: align,
            style: style,
          );
    if (ajuz.isEmpty) return half(sadr, TextAlign.start);
    if (sideBySide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: half(sadr, TextAlign.start)),
          const SizedBox(width: gap),
          Expanded(child: half(ajuz, TextAlign.end)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [half(sadr, TextAlign.start), half(ajuz, TextAlign.end)],
    );
  }

  List<InlineSpan> _spans(BuildContext context, String text) {
    final palette = context.palette;
    return [
      for (final run in marked!(text))
        if (run.found)
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
              decoration: BoxDecoration(
                color: palette.primaryTint,
                borderRadius: BorderRadius.circular(AppRadii.mark),
              ),
              child: Text(run.text, style: style.colored(palette.primary)),
            ),
          )
        else
          TextSpan(text: run.text),
    ];
  }
}

/// Whether every verse of [verses] fits side by side in [width] at
/// [style], its halves at their full size.
bool versesFitSideBySide(
  BuildContext context,
  Iterable<(String, String)> verses,
  TextStyle style,
  double width,
) {
  final scaler = MediaQuery.textScalerOf(context);
  final direction = Directionality.of(context);
  double measure(String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final w = painter.width;
    painter.dispose();
    return w;
  }

  var any = false;
  for (final (sadr, ajuz) in verses) {
    if (ajuz.isEmpty) continue;
    any = true;
    final half = (width - VerseHalves.gap) / 2;
    if (measure(sadr) > half || measure(ajuz) > half) return false;
  }
  return any;
}

/// The handle at the top of a sheet.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: AppSizes.handleWidth,
      height: AppSizes.handleHeight,
      decoration: BoxDecoration(
        color: context.palette.border,
        borderRadius: BorderRadius.circular(AppRadii.handle),
      ),
    ),
  );
}

/// A field that looks like the search field and opens the search when
/// tapped, or is it, when given a [controller].
class VerseSearchField extends StatelessWidget {
  const VerseSearchField({
    super.key,
    required this.hint,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.onTap,
    this.onClear,
  });

  final String hint;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Without a controller: what tapping the field does.
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  static const Key clearKey = Key('verse-search-clear');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final controller = this.controller;
    final focus = focusNode;
    Widget box(bool focused, Widget child) => AnimatedContainer(
      duration: kThemeChangeDuration,
      constraints: const BoxConstraints(minHeight: AppSizes.verseField),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadii.field),
        border: Border.all(
          color: focused ? palette.primary : palette.border,
          width: focused ? AppSizes.focusBorder : AppSizes.border,
        ),
      ),
      child: child,
    );
    final icon = Icon(
      Icons.search_outlined,
      size: AppSizes.smallIcon,
      color: palette.text2,
    );
    if (controller == null) {
      return Semantics(
        button: true,
        label: hint,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.field),
          child: box(
            false,
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.x12,
              ),
              child: Row(
                children: [
                  icon,
                  const SizedBox(width: AppSpacing.x8),
                  Expanded(
                    child: Text(
                      hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.verseField.colored(palette.text3),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge([controller, ?focus]),
      builder: (context, _) => box(
        focus?.hasFocus ?? false,
        Row(
          children: [
            const SizedBox(width: AppSpacing.x12),
            icon,
            const SizedBox(width: AppSpacing.x8),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focus,
                autofocus: autofocus,
                style: typography.verseField,
                cursorColor: palette.primary,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: typography.verseField.colored(palette.text3),
                  hintMaxLines: 1,
                ),
              ),
            ),
            if (controller.text.isEmpty)
              const SizedBox(width: AppSpacing.x12)
            else
              Semantics(
                button: true,
                label: Strings.clearSearch,
                excludeSemantics: true,
                child: InkResponse(
                  key: clearKey,
                  onTap: onClear ?? controller.clear,
                  radius: AppSizes.searchField / 2,
                  child: SizedBox.square(
                    dimension: AppSizes.iconButton,
                    child: Icon(
                      Icons.cancel_outlined,
                      size: AppSizes.smallIcon,
                      color: palette.text3,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
