import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/strings.dart';
import 'result_models.dart';

/// Hands a text to the share sheet of the system. Tests replace it.
final shareTextProvider = Provider<Future<void> Function(String text)>(
  (ref) =>
      (text) => SharePlus.instance.share(ShareParams(text: text)),
);

/// The result of [view] as plain text, to be shared.
String shareTextOf(AnalysisView view) {
  final fit = view.fit;
  final breakInfo = view.breakInfo;
  final qafiya = view.qafiya;
  return [
    view.sadr,
    if (view.ajuz.isNotEmpty) view.ajuz,
    '',
    if (fit != null) ...[
      '${fit.title}${Strings.dot}${fit.summary}',
    ] else if (breakInfo != null) ...[
      '${view.isHalf ? Strings.brokenHalf : Strings.brokenVerse}${Strings.dot}'
          '${Strings.nearestMeter} ${breakInfo.meter}',
      for (final mismatch in breakInfo.mismatches)
        '${mismatch.title}: ${mismatch.sentence}',
    ],
    for (final half in view.halves)
      if (half.feet.isNotEmpty)
        '${half.title}: ${[for (final foot in half.feet) foot.name].join(' ')}',
    if (qafiya != null)
      for (final row in qafiya.rows.take(2)) '${row.label}: ${row.value}',
    '',
    Strings.appName,
  ].join('\n');
}
