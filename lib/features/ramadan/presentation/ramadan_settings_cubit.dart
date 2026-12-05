import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/storage/local_store.dart';
import '../domain/ramadan_prefs.dart';

/// Settings → "التاريخ الهجري ورمضان". State = the saved [RamadanPrefs].
///
/// Optimistic like the other settings: emit, save, then [_onChanged] lets
/// the app react (rebuild the notification plan, refresh Today's header).
class RamadanSettingsCubit extends Cubit<RamadanPrefs> {
  RamadanSettingsCubit(this._store, {this._onChanged}) : super(RamadanPrefs.fromStore(_store));

  final LocalStore _store;
  final void Function()? _onChanged;

  Future<void> _save(RamadanPrefs next) async {
    if (next == state) return;
    emit(next);
    await next.saveTo(_store);
    _onChanged?.call();
  }

  Future<void> setAdjust(int days) => _save(state.copyWith(hijriAdjust: days));

  Future<void> setMode(RamadanMode mode) => _save(state.copyWith(mode: mode));

  Future<void> setSuhoorReminder({required bool on}) => _save(state.copyWith(suhoorReminder: on));

  Future<void> setQuranTarget(int pages) => _save(state.copyWith(quranTarget: pages));

  /// Next value in [RamadanPrefs.quranTargets] (tap to cycle 0 → 10 → 20).
  Future<void> cycleQuranTarget() {
    const options = RamadanPrefs.quranTargets;
    final i = options.indexOf(state.quranTarget);
    return setQuranTarget(options[(i + 1) % options.length]);
  }
}
