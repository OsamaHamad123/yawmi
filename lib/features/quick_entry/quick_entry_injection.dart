import 'package:get_it/get_it.dart';

import '../../core/design_system/design_system.dart';
import '../../core/l10n/strings_ar.dart';
import '../../core/router/quick_log.dart';
import '../today/presentation/today_cubit.dart';
import 'presentation/quick_entry_actions.dart';

/// Plugs one-line entry ("قهوة ٤٥") into the (+) sheet: the preview the
/// sheet shows while typing, and the save on Enter. Call after the today
/// feature (the cubit is resolved lazily, per entry).
void registerQuickEntryFeature(GetIt sl) {
  if (!sl.isRegistered<QuickLogRegistry>()) return;
  sl<QuickLogRegistry>()
    ..entryPreview = describeQuickEntry
    ..register(QuickLogKind.entry, (context, request) async {
      final cubit = sl<TodayCubit>()..ensureLoaded();
      final ok = await QuickEntryActions(cubit).save(context, request.text ?? '');
      if (!ok && context.mounted) {
        showDsUndoSnackBar(context, message: QuickEntryStrings.notUnderstood);
      }
    });
}
