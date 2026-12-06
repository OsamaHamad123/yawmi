import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/program/program_calendar.dart';
import '../../core/storage/local_store.dart';
import '../../core/utils/dates.dart';
import '../notifications/domain/notification_scheduler.dart';
import '../week/domain/tasks_repository.dart';
import 'data/supabase_ai_notes_repository.dart';
import 'domain/ai_note.dart';
import 'domain/ai_notes_repository.dart';
import 'presentation/ai_notes_cubit.dart';

/// Claude's notes (docs/ai/): only when the app talks to Supabase (not in
/// demo mode, see demo_injection).
void registerAiFeature(GetIt sl) {
  if (!sl.isRegistered<SupabaseClient>() || sl.isRegistered<AiNotesRepository>()) return;
  sl
    ..registerLazySingleton<AiNotesRepository>(() => SupabaseAiNotesRepository(sl(), sl()))
    ..registerLazySingleton<AiNotesCubit>(
      () => AiNotesCubit(
        sl(),
        // A new plan for tomorrow changes the 07:30 brief.
        onPlanChanged: () async {
          if (sl.isRegistered<NotificationScheduler>()) {
            await sl<NotificationScheduler>().rescheduleAll();
          }
        },
        addTask: (t) async {
          if (!sl.isRegistered<TasksRepository>()) return;
          final week = ProgramCalendar.sundayOnOrBefore(Dates.logicalDate(DateTime.now()));
          await sl<TasksRepository>().add(weekStart: week, title: t.title, areaId: t.areaId);
        },
      ),
      dispose: (c) => c.close(),
    );
}

/// Pulls what Claude wrote since last time (app start / resume).
void refreshClaudeNotes(GetIt sl) {
  if (sl.isRegistered<AiNotesCubit>()) unawaited(sl<AiNotesCubit>().refresh());
}

/// Claude's plan for [day] from the cache: the 07:30 brief and the
/// Tomorrow card's ideas use it (works in the background isolate too).
String? cachedClaudeMainTask(LocalStore store, DateTime day) =>
    AiNotes.mainTaskFor(SupabaseAiNotesRepository.readCache(store), day);
