import 'package:go_router/go_router.dart';

import '../core/connection/connection_check_screen.dart';

/// Routes grow feature by feature; phase 2 adds the auth redirect.
final appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const ConnectionCheckScreen(),
    ),
  ],
);
