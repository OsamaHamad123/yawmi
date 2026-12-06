import 'package:get_it/get_it.dart';

import '../../core/router/quick_log.dart';
import '../../core/storage/local_store.dart';
import '../../core/sync/sync_queue.dart';
import '../ai/domain/ai_notes_repository.dart';
import '../ai/presentation/ai_notes_cubit.dart';
import '../auth/domain/auth_repository.dart';
import '../notifications/domain/notification_scheduler.dart';
import '../quick_entry/domain/entry_inbox.dart';
import '../quick_entry/presentation/inbox_applier.dart';
import '../week/domain/ai_review_service.dart';
import '../work_hours/domain/work_timer_notifier.dart';
import 'data/demo_auth_repository.dart';
import 'data/demo_sync_remote.dart';

/// Demo mode (`--dart-define=DEMO=true`): swaps the pieces that would talk
/// to the outside world, after the normal registration. Lazy singletons
/// aren't built yet at this point, so replacing them is safe.
///
/// - Auth: always signed in as a fake user (no sign-in screen).
/// - Sync: the queue drains into [DemoSyncRemote] (nothing is sent).
/// - Notifications: none (fake prayer / log reminders on a real phone
///   would be confusing).
/// Repository reads still try Supabase, but the client points at an
/// unreachable local address (see main), so they fail fast and the
/// screens keep the seeded cache.
void registerDemoOverrides(GetIt sl) {
  sl
    ..unregister<AuthRepository>()
    ..registerLazySingleton<AuthRepository>(DemoAuthRepository.new)
    ..unregister<SyncQueue>()
    ..registerLazySingleton<SyncQueue>(
      () => SyncQueue.withRemote(sl<LocalStore>(), DemoSyncRemote()),
    )
    ..unregister<NotificationScheduler>()
    ..registerLazySingleton<NotificationScheduler>(NoopNotificationScheduler.new)
    ..unregister<WorkTimerNotifier>()
    ..registerLazySingleton<WorkTimerNotifier>(() => const NoopWorkTimerNotifier())
    // No AI calls in the demo (the screenshots / offline build).
    ..unregister<AiReviewService>()
    ..unregister<EntryInbox>()
    ..unregister<InboxApplier>();
  if (sl.isRegistered<AiNotesCubit>()) {
    sl
      ..unregister<AiNotesCubit>()
      ..unregister<AiNotesRepository>();
  }
  if (sl.isRegistered<QuickLogRegistry>()) sl<QuickLogRegistry>().entryFallback = false;
}
