import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/storage/local_store.dart';
import '../../domain/today_tile_prefs.dart';

/// Settings → "مربعات اليوم". State = the saved [TodayTilePrefs].
///
/// Optimistic like the other settings: emit, save, then [_onChanged] lets
/// Today re-derive its tiles.
class TodayTilesSettingsCubit extends Cubit<TodayTilePrefs> {
  TodayTilesSettingsCubit(this._store, {this._onChanged}) : super(TodayTilePrefs.fromStore(_store));

  final LocalStore _store;
  final void Function()? _onChanged;

  Future<void> set(TodayTileKind kind, TileVisibility v) async {
    final next = state.withKind(kind, v);
    if (next == state) return;
    emit(next);
    await next.saveTo(_store);
    _onChanged?.call();
  }
}
