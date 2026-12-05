import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/sync/sync_error.dart';
import '../domain/backup_format.dart';
import '../domain/backup_service.dart';

enum BackupBusy { none, exporting, importing }

enum BackupMessage { offline, exportFailed, badFile, restoreFailed, restored }

class BackupState extends Equatable {
  const BackupState({
    this.busy = BackupBusy.none,
    this.message,
    this.restored = 0,
  });

  final BackupBusy busy;

  /// One-shot SnackBar text, cleared by [BackupCubit.clearMessage].
  final BackupMessage? message;

  /// Rows restored by the last import (for [BackupMessage.restored]).
  final int restored;

  @override
  List<Object?> get props => [busy, message, restored];
}

/// Settings rows "نسخة احتياطية" / "رجّع من نسخة احتياطية".
class BackupCubit extends Cubit<BackupState> {
  BackupCubit(this._service) : super(const BackupState());

  final BackupService _service;

  Future<void> export() async {
    if (state.busy != BackupBusy.none) return;
    emit(const BackupState(busy: BackupBusy.exporting));
    try {
      await _service.exportBackup();
      _done();
    } on BackupOfflineException {
      _done(BackupMessage.offline);
    } catch (_) {
      _done(BackupMessage.exportFailed);
    }
  }

  Future<void> import() async {
    if (state.busy != BackupBusy.none) return;
    emit(const BackupState(busy: BackupBusy.importing));
    try {
      final n = await _service.importBackup();
      _done(n == null ? null : BackupMessage.restored, n ?? 0);
    } on BackupFormatException {
      _done(BackupMessage.badFile);
    } on BackupOfflineException catch (e) {
      // The server refusing a row (e.g. a constraint) is not "offline".
      final transient =
          e.cause == null ||
          classifySyncError(e.cause!) == SyncErrorKind.transient;
      _done(transient ? BackupMessage.offline : BackupMessage.restoreFailed);
    } catch (_) {
      _done(BackupMessage.restoreFailed);
    }
  }

  void _done([BackupMessage? message, int restored = 0]) {
    if (!isClosed) emit(BackupState(message: message, restored: restored));
  }

  void clearMessage() => emit(BackupState(busy: state.busy));
}
