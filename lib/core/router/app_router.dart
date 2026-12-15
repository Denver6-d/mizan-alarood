import 'package:arood_engine/arood_engine.dart' show foldLetterForms;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analyzer/input/input_screen.dart';
import '../../features/analyzer/result/result_screen.dart';
import '../../features/analyzer/verse_text.dart';
import '../../features/library/ui/diwan_screen.dart';
import '../../features/library/ui/library_screen.dart';
import '../../features/library/ui/library_search_screen.dart';
import '../../features/library/ui/poem_screen.dart';
import '../../features/library/ui/sources_screen.dart';
import '../../features/meters/meters_screen.dart';
import '../../features/settings/settings_screen.dart';
import 'app_routes.dart';
import 'app_shell.dart';

/// The router of the app. One per [ProviderScope], so each test gets its own.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.analyzer,
    routes: [
      // The three places of the bottom bar, each with its own history.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.analyzer,
                builder: (context, state) => const InputScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.library,
                builder: (context, state) => const LibraryScreen(),
                routes: [
                  GoRoute(
                    path: AppRoutes.librarySearchSegment,
                    builder: (context, state) => const LibrarySearchScreen(),
                  ),
                  GoRoute(
                    path: 'diwan/:${AppRoutes.packParameter}',
                    builder: (context, state) => DiwanScreen(
                      pack: state.pathParameters[AppRoutes.packParameter]!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'poem/:${AppRoutes.poemParameter}',
                        builder: (context, state) => PoemScreen(
                          pack: state.pathParameters[AppRoutes.packParameter]!,
                          poem:
                              int.tryParse(
                                state.pathParameters[AppRoutes.poemParameter] ??
                                    '',
                              ) ??
                              0,
                          verse: int.tryParse(
                            state.uri.queryParameters[AppRoutes
                                    .verseParameter] ??
                                '',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.meters,
                builder: (context, state) => const MetersScreen(),
                routes: [
                  GoRoute(
                    path: ':${AppRoutes.meterParameter}',
                    builder: (context, state) => MeterDetailScreen(
                      number:
                          int.tryParse(
                            state.pathParameters[AppRoutes.meterParameter] ??
                                '',
                          ) ??
                          0,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Above the bar: a result and the settings fill the screen.
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: AppRoutes.privacySegment,
            builder: (context, state) => const PrivacyScreen(),
          ),
          GoRoute(
            path: AppRoutes.sourcesSegment,
            builder: (context, state) => const SourcesScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.resultPath,
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return ResultScreen(
            // The letters of other keyboards and of PDFs are brought to
            // the Arabic block here, once, as the engine reads them: the
            // screens after this cut the words of the same text it does.
            verse: VerseText(
              foldLetterForms(query[AppRoutes.sadrParameter] ?? ''),
              foldLetterForms(query[AppRoutes.ajuzParameter] ?? ''),
              meter: query[AppRoutes.preferredMeterParameter],
              isHalf: query[AppRoutes.modeParameter] == AppRoutes.halfMode,
            ),
          );
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
