import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/settings/presentation/settings_cubit.dart';

class _MockProfiles extends Mock implements ProfileRepository {}

class _MockScheduler extends Mock implements NotificationScheduler {}

class _MockAuth extends Mock implements AuthRepository {}

void main() {
  late Directory dir;
  late LocalStore store;
  final profiles = _MockProfiles();
  final scheduler = _MockScheduler();
  final auth = _MockAuth();

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_signout_');
    store = LocalStore();
    await store.initForTest(dir.path);
    when(profiles.current).thenReturn(Profile(userId: 'u1', programStart: DateTime(2026, 12, 6)));
    when(scheduler.cancelAll).thenAnswer((_) async {});
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('sign-out wipes the cache but keeps unsent writes and reports them', () async {
    when(auth.signOut).thenAnswer((_) async {});
    await store.put('days', '2026-12-10', {'fajr': true});
    await store.put('sync_queue', 'op_1', {'table': 'days', 'uid': 'u1'});
    await store.put('sync_dead_letters', 'op_0', {'table': 'expenses'});
    final cubit = SettingsCubit(profiles, scheduler, store, auth);

    final left = await cubit.signOut();

    expect(left, 2);
    expect(store.get('days', '2026-12-10'), isNull);
    expect(store.get('sync_queue', 'op_1'), isNotNull);
    await cubit.close();
  });

  test('a failed sign-out keeps everything and returns -1', () async {
    when(auth.signOut).thenThrow(Exception('offline'));
    await store.put('days', '2026-12-10', {'fajr': true});
    final cubit = SettingsCubit(profiles, scheduler, store, auth);
    expect(await cubit.signOut(), -1);
    expect(store.get('days', '2026-12-10'), isNotNull);
    await cubit.close();
  });
}
