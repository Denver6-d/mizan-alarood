import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/page_scroll.dart';
import '../../../core/widgets/system_inset_strip.dart';

/// The notice of the library's texts: their sources and licences.
final libraryNoticeProvider = FutureProvider<String>(
  (ref) => rootBundle.loadString('assets/library/NOTICE.txt'),
);

/// المصادر والتراخيص: where the texts of the library come from, under
/// which licences, and that the app is free.
class SourcesScreen extends ConsumerWidget {
  const SourcesScreen({super.key});

  static final RegExp _latin = RegExp('^[A-Za-z0-9]');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typography = context.typography;
    final notice = ref.watch(libraryNoticeProvider).value ?? '';
    final paragraphs = [
      for (final p in notice.split(RegExp(r'\n\s*\n')))
        // A paragraph's lines are joined; the rule between the two halves
        // is left out.
        if (p.trim().isNotEmpty && !p.trim().startsWith('─'))
          p.trim().replaceAll(RegExp(r'\s*\n\s*'), ' '),
    ];
    return Scaffold(
      appBar: const AppTopBar(title: Strings.sourcesAndLicences),
      bottomNavigationBar: const SystemInsetStrip(),
      body: PageScroll(
        children: [
          for (final (n, p) in paragraphs.indexed) ...[
            if (n > 0) const SizedBox(height: AppSpacing.stack),
            // The English half of the notice reads left to right.
            Directionality(
              textDirection: _latin.hasMatch(p)
                  ? TextDirection.ltr
                  : TextDirection.rtl,
              child: Text(
                p,
                style: n == 0 ? typography.body.semiBold : typography.body,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
