import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai/presentation/ask_daab_page.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/presentation/sign_in_page.dart';
import '../../features/catch_up/presentation/catch_up_page.dart';
import '../../features/money/presentation/money_page.dart';
import '../../features/onboarding/domain/onboarding_repository.dart';
import '../../features/onboarding/presentation/onboarding_page.dart';
import '../../features/progress/presentation/progress_page.dart';
import '../../features/roadmap/presentation/roadmap_area_page.dart';
import '../../features/roadmap/presentation/roadmap_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/today/presentation/today_page.dart';
import '../../features/week/presentation/week_page.dart';
import '../design_system/gallery/gallery_page.dart';
import 'deep_links.dart';
import 'home_shell.dart';
import 'quick_log.dart';
import 'routes.dart';

export 'routes.dart';

/// Pure redirect rule, kept out of [buildRouter] so it can be unit-tested:
///
/// 1. A deep link (`daab://…`, `/log/…`) is translated first. Quick-log
///    links are handed to [onQuickLog] (the shell opens them once it is on
///    screen) and the user lands on Today.
/// 2. Signed out → sign-in (the deep link stays pending until after).
/// 3. Signed in, onboarding not done on this device → onboarding.
/// 4. Done, but sitting on sign-in / onboarding / `/` → Today.
String? resolveRedirect({
  required Uri uri,
  required bool signedIn,
  required bool onboardingDone,
  void Function(QuickLogRequest request)? onQuickLog,
}) {
  final link = DeepLinks.parse(uri);
  final String? target = switch (link) {
    QuickLogLink(:final request) => () {
      onQuickLog?.call(request);
      return Routes.today;
    }(),
    OpenLocation(:final location) => location,
    null => null,
  };

  final path = uri.path.isEmpty ? '/' : uri.path;
  final String want;
  if (!signedIn) {
    want = Routes.signIn;
  } else if (!onboardingDone) {
    want = Routes.onboarding;
  } else if (target != null) {
    want = target;
  } else if (path == Routes.signIn || path == Routes.onboarding || path == '/') {
    want = Routes.today;
  } else {
    return null;
  }
  // Already there (and not a deep link that still needs rewriting).
  if (target == null && want == path) return null;
  if (want == uri.toString()) return null;
  return want;
}

/// go_router with a bottom-nav shell (StatefulShellRoute keeps each tab's
/// state alive), auth + onboarding redirects, and deep links.
GoRouter buildRouter({
  required AuthRepository auth,
  required OnboardingRepository onboarding,
  required QuickLogRegistry quickLog,
  required PendingQuickLog pendingQuickLog,
  String initialLocation = Routes.today,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: Listenable.merge([
      _StreamListenable(auth.signedInChanges),
      _StreamListenable(onboarding.doneChanges),
    ]),
    redirect: (context, state) => resolveRedirect(
      uri: state.uri,
      signedIn: auth.isSignedIn,
      onboardingDone: onboarding.isDone,
      onQuickLog: (r) => pendingQuickLog.value = r,
    ),
    // Unknown location (e.g. a mistyped link): go home instead of an error page.
    onException: (_, _, router) => router.go(Routes.today),
    routes: [
      GoRoute(path: Routes.signIn, builder: (_, _) => const SignInPage()),
      GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingPage()),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsPage()),
      GoRoute(path: Routes.catchUp, builder: (_, _) => const CatchUpPage()),
      GoRoute(path: Routes.ask, builder: (_, _) => const AskDaabPage()),
      // Placeholders so `/log/...` paths match; the redirect always rewrites
      // them to Today before they build.
      GoRoute(path: '/log/:kind', redirect: (_, _) => Routes.today),
      if (kDebugMode) GoRoute(path: Routes.devGallery, builder: (_, _) => const GalleryPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) =>
            HomeShell(shell: shell, quickLog: quickLog, pendingQuickLog: pendingQuickLog),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.today, builder: (_, _) => const TodayPage())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.week,
                builder: (_, _) => const WeekPage(),
                // The plan lives with the week: pushed on top of it (the
                // tab bar stays, back returns to Week).
                routes: [
                  GoRoute(
                    path: 'roadmap',
                    builder: (_, _) => const RoadmapPage(),
                    routes: [
                      GoRoute(
                        path: 'area/:id',
                        builder: (_, state) => RoadmapAreaPage(areaId: state.pathParameters['id']!),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.money, builder: (_, _) => const MoneyPage())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.progress,
                builder: (_, _) => const ProgressPage(),
                // Old (v2.2) plan paths, e.g. from a saved link.
                routes: [
                  GoRoute(
                    path: 'roadmap',
                    redirect: (_, _) => Routes.roadmap,
                    routes: [
                      GoRoute(
                        path: 'area/:id',
                        redirect: (_, state) => Routes.roadmapArea(state.pathParameters['id']!),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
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
