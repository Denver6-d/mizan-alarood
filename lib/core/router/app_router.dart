import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analyzer/input/input_screen.dart';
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
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
