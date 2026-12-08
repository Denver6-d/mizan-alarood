import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analyzer/input/input_screen.dart';
import '../../features/analyzer/result/result_screen.dart';
import '../../features/analyzer/verse_text.dart';
import 'app_routes.dart';

/// The router of the app. One per [ProviderScope], so each test gets its own.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.analyzer,
    routes: [
      GoRoute(
        path: AppRoutes.analyzer,
        builder: (context, state) => const InputScreen(),
      ),
      GoRoute(
        path: AppRoutes.resultPath,
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return ResultScreen(
            verse: VerseText(
              query[AppRoutes.sadrParameter] ?? '',
              query[AppRoutes.ajuzParameter] ?? '',
            ),
          );
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
