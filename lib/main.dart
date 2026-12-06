import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/background/background_jobs.dart';
import 'core/config/demo_mode.dart';
import 'core/config/env.dart';
import 'core/di/injection.dart';
import 'core/l10n/strings_ar.dart';
import 'core/program/areas_repository.dart';
import 'core/storage/cipher_key_store.dart';
import 'core/storage/local_store.dart';
import 'core/sync/sync_queue.dart';
import 'core/theme/font_licenses.dart';
import 'core/time/day_boundary_prefs.dart';
import 'features/auth/domain/auth_repository.dart';
import 'features/demo/data/demo_seeder.dart';
import 'features/demo/demo_injection.dart';
import 'features/focus/presentation/focus_cubit.dart';
import 'features/home_widget/data/home_widget_sync.dart';
import 'features/notifications/data/notification_action_handler.dart';
import 'features/notifications/domain/notification_scheduler.dart';
import 'features/notifications/notifications_lifecycle.dart';
import 'features/profile/domain/profile_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();

  if (DemoMode.enabled) return _runDemo();

  if (!Env.isConfigured) {
    runApp(const _MissingEnvApp());
    return;
  }

  // Order matters: cache first (instant UI), then Supabase restores the
  // session from secure storage without any network call.
  final store = LocalStore();
  await store.init();
  DayBoundaryPrefs.apply(store); // before any "which day is it?" read
  await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabaseKey);
  configureDependencies(store: store, client: Supabase.instance.client);

  // "صلّيت ✓" taps made while the app was closed live only in the cache:
  // queue their sync before Today's first fetch can overwrite them.
  if (sl<AuthRepository>().isSignedIn) {
    try {
      await sl<NotificationActionHandler>().replayPending();
    } catch (e) {
      debugPrint('Replaying notification marks failed: $e');
    }
  }

  runApp(const YawmiApp());

  // Everything below is background work: never block the first frame on it.
  unawaited(_warmUp());
}

Future<void> _warmUp() async {
  final sync = sl<SyncQueue>()..startPeriodic();
  final notifications = sl<NotificationScheduler>();
  await notifications.init();
  // Daily WorkManager job (callbackDispatcher) + background-isolate bridge
  // + permission request after the first sign-in. See lib/core/background.
  await BackgroundJobs.init();
  sl<NotificationsLifecycle>().start();
  // Home-screen widget: follows Today + auth, handles widget taps.
  unawaited(sl<HomeWidgetSync>().start());
  if (!sl<AuthRepository>().isSignedIn) return;
  // A focus session that ended while the app was dead is counted now, and
  // a running one gets its countdown + notification back.
  unawaited(sl<FocusCubit>().load());
  await Future.wait([
    sync.flush(),
    sl<ProfileRepository>().refresh(),
    sl<AreasRepository>().refresh(),
  ]);
  await notifications.rescheduleAll();
  // No permission prompt here any more: the onboarding asks, after
  // explaining why (pre-permission screen). Settings covers "later".
}

/// `--dart-define=DEMO=true`: fake data, no Supabase, no sync, no
/// notifications (docs/demo-mode.md). Its own cache folder, with a key that
/// lives only in memory, so every start is a fresh, identical demo and the
/// real cache is never touched.
Future<void> _runDemo() async {
  final store = LocalStore(keys: MemoryCipherKeyStore(), subDir: 'yawmi_demo');
  await store.init();
  await DemoSeeder(store).seed();
  // An unreachable local address: every read fails at once (connection
  // refused) and the screens keep the seeded cache. No session storage, so
  // the real account's session is never read.
  await Supabase.initialize(
    url: 'http://127.0.0.1:9',
    publishableKey: 'demo',
    authOptions: const FlutterAuthClientOptions(localStorage: EmptyLocalStorage()),
  );
  configureDependencies(store: store, client: Supabase.instance.client);
  registerDemoOverrides(sl);
  runApp(const YawmiApp());
}

class _MissingEnvApp extends StatelessWidget {
  const _MissingEnvApp();

  @override
  Widget build(BuildContext context) => const MaterialApp(
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(S.missingEnv, textDirection: TextDirection.rtl),
        ),
      ),
    ),
  );
}
