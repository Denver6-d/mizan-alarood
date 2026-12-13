import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analyzer/input/input_screen.dart';
import '../../features/analyzer/result/result_screen.dart';
import '../../features/analyzer/verse_text.dart';
import '../../features/meters/meters_screen.dart';
import '../../features/settings/settings_screen.dart';
import 'app_routes.dart';
import 'app_shell.dart';

/// The router of the app. One per [ProviderScope], so each test gets its own.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.analyzer,
    routes: [
      // The two places of the bottom bar, each with its own history.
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
        ],
      ),
      GoRoute(
        path: AppRoutes.resultPath,
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return ResultScreen(
            verse: VerseText(
              query[AppRoutes.sadrParameter] ?? '',
              query[AppRoutes.ajuzParameter] ?? '',
              meter: query[AppRoutes.preferredMeterParameter],
            ),
          );
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
