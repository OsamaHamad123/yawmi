import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/design_system/design_system.dart';
import '../../core/l10n/strings_ar.dart';
import '../../core/router/quick_log.dart';
import '../../core/voice/speech_voice_input.dart';
import '../today/presentation/today_cubit.dart';
import 'data/supabase_entry_inbox.dart';
import 'domain/entry_inbox.dart';
import 'presentation/inbox_applier.dart';
import 'presentation/quick_entry_actions.dart';

/// Plugs one-line entry ("قهوة ٤٥") into the (+) sheet: the preview the
/// sheet shows while typing, and the save on Enter. Lines the device can't
/// read are queued for Claude ([EntryInbox]) when the app talks to
/// Supabase; [InboxApplier] saves what Claude made of them. Call after the
/// today feature (the cubit is resolved lazily).
void registerQuickEntryFeature(GetIt sl) {
  if (!sl.isRegistered<QuickLogRegistry>()) return;
  if (sl.isRegistered<SupabaseClient>() && !sl.isRegistered<EntryInbox>()) {
    sl
      ..registerLazySingleton<EntryInbox>(() => SupabaseEntryInbox(sl()))
      ..registerLazySingleton<InboxApplier>(() => InboxApplier(() => sl<TodayCubit>(), sl()));
  }
  sl<QuickLogRegistry>()
    ..entryPreview = describeQuickEntry
    // Demo mode turns this off again (no Claude there).
    ..entryFallback = sl.isRegistered<EntryInbox>()
    // Mic in the field: the phone's own recognizer (real app only).
    ..voice = sl.isRegistered<SupabaseClient>() ? SpeechVoiceInput() : null
    ..register(QuickLogKind.entry, (context, request) async {
      final text = request.text ?? '';
      final cubit = sl<TodayCubit>()..ensureLoaded();
      if (await QuickEntryActions(cubit).save(context, text) || !context.mounted) return;
      final inbox = sl.isRegistered<EntryInbox>() ? sl<EntryInbox>() : null;
      if (inbox == null) {
        showDsUndoSnackBar(context, message: QuickEntryStrings.notUnderstood);
        return;
      }
      await sendToClaude(context, inbox, cubit, text);
    });
}

/// Queues [text] for Claude with when it was typed and which prayer was
/// due then, so it lands on the right day when it's processed later.
Future<void> sendToClaude(
  BuildContext context,
  EntryInbox inbox,
  TodayCubit cubit,
  String text,
) async {
  final due = cubit.prayerWindow();
  final ok = await inbox.send(text, typedAt: cubit.now(), duePrayer: due.prayer, dueDate: due.date);
  if (!context.mounted) return;
  showDsUndoSnackBar(
    context,
    message: ok ? QuickEntryStrings.claudeQueued : QuickEntryStrings.claudeSendFailed,
  );
}

/// Saves lines Claude has read since last time (app start / resume).
void applyClaudeInbox(GetIt sl) {
  if (sl.isRegistered<InboxApplier>()) unawaited(sl<InboxApplier>().run());
}
