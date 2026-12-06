import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/design_system/design_system.dart';
import '../../core/l10n/strings_ar.dart';
import '../../core/router/quick_log.dart';
import '../today/presentation/today_cubit.dart';
import 'data/supabase_entry_interpreter.dart';
import 'domain/entry_interpreter.dart';
import 'domain/quick_entry.dart';
import 'presentation/quick_entry_actions.dart';

/// Plugs one-line entry ("قهوة ٤٥") into the (+) sheet: the preview the
/// sheet shows while typing, and the save on Enter. Lines the device can't
/// read go to Claude ([EntryInterpreter]) when one is registered. Call after
/// the today feature (the cubit is resolved lazily, per entry).
void registerQuickEntryFeature(GetIt sl) {
  if (!sl.isRegistered<QuickLogRegistry>()) return;
  if (sl.isRegistered<SupabaseClient>() && !sl.isRegistered<EntryInterpreter>()) {
    sl.registerLazySingleton<EntryInterpreter>(() => SupabaseEntryInterpreter(sl()));
  }
  sl<QuickLogRegistry>()
    ..entryPreview = describeQuickEntry
    // Demo mode turns this off again (no AI calls there).
    ..entryFallback = sl.isRegistered<EntryInterpreter>()
    ..register(QuickLogKind.entry, (context, request) async {
      final text = request.text ?? '';
      final cubit = sl<TodayCubit>()..ensureLoaded();
      final actions = QuickEntryActions(cubit);
      if (await actions.save(context, text) || !context.mounted) return;
      final ai = sl.isRegistered<EntryInterpreter>() ? sl<EntryInterpreter>() : null;
      if (ai == null) {
        showDsUndoSnackBar(context, message: QuickEntryStrings.notUnderstood);
        return;
      }
      await askClaude(context, ai, actions, text, now: cubit.now());
    });
}

/// Sends [text] to Claude, then saves what came back (or says why not).
Future<void> askClaude(
  BuildContext context,
  EntryInterpreter ai,
  QuickEntryActions actions,
  String text, {
  required DateTime now,
}) async {
  showDsUndoSnackBar(context, message: QuickEntryStrings.claudeReading);
  final List<QuickEntry>? entries = await ai.interpret(text, now: now);
  if (!context.mounted) return;
  if (entries == null || entries.isEmpty) {
    showDsUndoSnackBar(
      context,
      message: entries == null ? QuickEntryStrings.claudeFailed : QuickEntryStrings.claudeNothing,
    );
    return;
  }
  await actions.saveAll(context, entries);
}
