import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/sync_error.dart';
import '../../auth/domain/auth_repository.dart';
import '../../notifications/domain/notification_scheduler.dart';
import '../domain/account_repository.dart';

enum DeleteAccountStatus { idle, deleting, offline, failed, deleted }

/// Settings → "احذف حسابي".
///
/// Order matters: the server first. If that fails nothing else happens
/// (the account and the device data stay as they were). Only after the
/// server said yes is the device wiped (ALL boxes, the sync queue too: its
/// writes belong to an account that no longer exists) and the session
/// dropped; the router then shows the sign-in screen by itself.
class DeleteAccountCubit extends Cubit<DeleteAccountStatus> {
  DeleteAccountCubit(this._account, this._auth, this._store, this._scheduler)
    : super(DeleteAccountStatus.idle);

  final AccountRepository _account;
  final AuthRepository _auth;
  final LocalStore _store;
  final NotificationScheduler _scheduler;

  Future<void> delete() async {
    if (state == DeleteAccountStatus.deleting) return;
    emit(DeleteAccountStatus.deleting);
    try {
      await _account.deleteAccount();
    } catch (e) {
      // Network-ish errors read as "offline"; a server refusal (e.g. the
      // migration isn't applied yet) as "failed". Either way nothing changed.
      emit(
        classifySyncError(e) == SyncErrorKind.transient
            ? DeleteAccountStatus.offline
            : DeleteAccountStatus.failed,
      );
      return;
    }
    // The account is gone: from here on, best effort, never "failed".
    try {
      await _scheduler.cancelAll();
    } catch (_) {}
    await _store.clearAll();
    try {
      // gotrue drops the local session first; the server call may then
      // 403/404 because the user no longer exists, which it ignores.
      await _auth.signOut();
    } catch (_) {}
    if (!isClosed) emit(DeleteAccountStatus.deleted);
  }

  void reset() => emit(DeleteAccountStatus.idle);
}
