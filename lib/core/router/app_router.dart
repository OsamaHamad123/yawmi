import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/presentation/sign_in_page.dart';
import '../../features/money/presentation/money_page.dart';
import '../../features/roadmap/presentation/roadmap_area_page.dart';
import '../../features/roadmap/presentation/roadmap_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/stats/presentation/stats_page.dart';
import '../../features/today/presentation/today_page.dart';
import '../../features/week/presentation/week_page.dart';
import 'home_shell.dart';

/// Route paths in one place.
abstract final class Routes {
  static const signIn = '/sign-in';
  static const today = '/today';
  static const week = '/week';
  static const roadmap = '/roadmap';
  static String roadmapArea(String areaId) => '/roadmap/area/$areaId';
  static const money = '/money';
  static const stats = '/stats';
  static const settings = '/settings';
}

/// go_router with a bottom-nav shell (StatefulShellRoute keeps each tab's
/// state alive) and an auth redirect: signed out → /sign-in.
GoRouter buildRouter(AuthRepository auth) {
  return GoRouter(
    initialLocation: Routes.today,
    refreshListenable: _StreamListenable(auth.signedInChanges),
    redirect: (context, state) {
      final signedIn = auth.isSignedIn;
      final onSignIn = state.matchedLocation == Routes.signIn;
      if (!signedIn && !onSignIn) return Routes.signIn;
      if (signedIn && onSignIn) return Routes.today;
      return null;
    },
    routes: [
      GoRoute(path: Routes.signIn, builder: (_, _) => const SignInPage()),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.today, builder: (_, _) => const TodayPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.week, builder: (_, _) => const WeekPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.roadmap,
              builder: (_, _) => const RoadmapPage(),
              routes: [
                GoRoute(
                  path: 'area/:id',
                  builder: (_, state) => RoadmapAreaPage(areaId: state.pathParameters['id']!),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.money, builder: (_, _) => const MoneyPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.stats, builder: (_, _) => const StatsPage()),
          ]),
        ],
      ),
    ],
  );
}

/// Adapts a Stream into the Listenable go_router wants for re-running redirect.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    unawaited(_sub.cancel());
    super.dispose();
  }
}
