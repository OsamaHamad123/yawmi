import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/account/domain/account_repository.dart';
import 'package:yawmi/features/account/presentation/delete_account_cubit.dart';
import 'package:yawmi/features/account/presentation/delete_account_sheet.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';

class _MockAccount extends Mock implements AccountRepository {}

class _MockAuth extends Mock implements AuthRepository {}

class _MockScheduler extends Mock implements NotificationScheduler {}

void main() {
  late Directory dir;
  late LocalStore store;
  late _MockAccount account;
  late _MockAuth auth;
  late _MockScheduler scheduler;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_delete_account');
    store = LocalStore();
    await store.initForTest(dir.path);
    await store.put('days', '2026-12-05', {'fajr': true});
    await store.put('sync_queue', 'op_1', {'seq': 1});
    account = _MockAccount();
    auth = _MockAuth();
    scheduler = _MockScheduler();
    when(scheduler.cancelAll).thenAnswer((_) async {});
    when(auth.signOut).thenAnswer((_) async {});
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  DeleteAccountCubit build() =>
      DeleteAccountCubit(account, auth, store, scheduler);

  blocTest<DeleteAccountCubit, DeleteAccountStatus>(
    'server first, then wipes EVERYTHING (sync queue too) and signs out',
    setUp: () => when(account.deleteAccount).thenAnswer((_) async {}),
    build: build,
    act: (c) => c.delete(),
    expect: () => [DeleteAccountStatus.deleting, DeleteAccountStatus.deleted],
    verify: (_) {
      verifyInOrder([account.deleteAccount, scheduler.cancelAll, auth.signOut]);
      expect(store.keys('days'), isEmpty);
      expect(store.keys('sync_queue'), isEmpty);
    },
  );

  blocTest<DeleteAccountCubit, DeleteAccountStatus>(
    'offline: nothing is wiped, nobody is signed out',
    setUp: () =>
        when(account.deleteAccount).thenThrow(const SocketException('offline')),
    build: build,
    act: (c) => c.delete(),
    expect: () => [DeleteAccountStatus.deleting, DeleteAccountStatus.offline],
    verify: (_) {
      verifyNever(auth.signOut);
      expect(store.keys('days'), ['2026-12-05']);
      expect(store.keys('sync_queue'), ['op_1']);
    },
  );

  blocTest<DeleteAccountCubit, DeleteAccountStatus>(
    'server refusal (e.g. function missing) is "failed", data kept',
    setUp: () => when(account.deleteAccount).thenThrow(
      const PostgrestException(message: 'not found', code: 'PGRST202'),
    ),
    build: build,
    act: (c) => c.delete(),
    expect: () => [DeleteAccountStatus.deleting, DeleteAccountStatus.failed],
    verify: (_) => expect(store.keys('days'), ['2026-12-05']),
  );

  blocTest<DeleteAccountCubit, DeleteAccountStatus>(
    'a failing sign-out after the deletion still ends in "deleted"',
    setUp: () {
      when(account.deleteAccount).thenAnswer((_) async {});
      when(auth.signOut).thenThrow(Exception('403'));
    },
    build: build,
    act: (c) => c.delete(),
    expect: () => [DeleteAccountStatus.deleting, DeleteAccountStatus.deleted],
  );

  test('typed confirmation must be exactly the word', () {
    expect(DeleteAccountForm.confirmed('احذف'), isTrue);
    expect(DeleteAccountForm.confirmed('  احذف '), isTrue);
    expect(DeleteAccountForm.confirmed('احذ'), isFalse);
    expect(DeleteAccountForm.confirmed(''), isFalse);
  });
}
