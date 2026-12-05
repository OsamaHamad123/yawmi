import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/sync/sync_queue.dart';
import 'package:yawmi/core/sync/sync_remote.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/settings/presentation/settings_cubit.dart';
import 'package:yawmi/features/settings/presentation/settings_page.dart';
import 'package:yawmi/features/settings/presentation/sync_cubit.dart';

class _MockProfiles extends Mock implements ProfileRepository {}

class _MockScheduler extends Mock implements NotificationScheduler {}

class _MockAuth extends Mock implements AuthRepository {}

/// Always offline: writes stay pending, like a phone with no network.
class _OfflineRemote implements SyncRemote {
  @override
  String? get currentUserId => 'u1';

  @override
  Future<void> upsert(String table, Map<String, dynamic> row, {String? onConflict}) =>
      throw const SocketException('offline');

  @override
  Future<void> delete(String table, Map<String, Object> match) =>
      throw const SocketException('offline');

  @override
  Future<void> refreshSession() async {}
}

/// In-memory LocalStore: Hive's file IO never completes inside
/// testWidgets' fake-async zone, so widget tests keep everything in maps.
class _MemStore extends LocalStore {
  final _boxes = <String, Map<String, Map<String, dynamic>>>{};
  Map<String, Map<String, dynamic>> _b(String box) => _boxes.putIfAbsent(box, () => {});

  @override
  Map<String, dynamic>? get(String box, String key) => _b(box)[key];
  @override
  Iterable<String> keys(String box) => _b(box).keys.toList();
  @override
  List<Map<String, dynamic>> values(String box) => _b(box).values.toList();
  @override
  Map<String, Map<String, dynamic>> entries(String box) => Map.of(_b(box));
  @override
  Future<void> put(String box, String key, Map<String, dynamic> value) async =>
      _b(box)[key] = value;
  @override
  Future<void> putAll(String box, Map<String, Map<String, dynamic>> items) async =>
      _b(box).addAll(items);
  @override
  Future<void> delete(String box, String key) async => _b(box).remove(key);
  @override
  Future<void> clear(String box) async => _b(box).clear();
  @override
  Future<void> clearAll({Set<String> keep = const {}}) async {
    for (final e in _boxes.entries) {
      if (!keep.contains(e.key)) e.value.clear();
    }
  }
}

void main() {
  late LocalStore store;
  late SyncQueue queue;
  late _MockAuth auth;
  late _MockScheduler scheduler;
  final profiles = _MockProfiles();
  final profile = Profile(userId: 'u1', programStart: DateTime(2026, 12, 6), usdEgpRate: 50);

  setUp(() async {
    store = _MemStore();
    queue = SyncQueue.withRemote(store, _OfflineRemote());
    auth = _MockAuth();
    scheduler = _MockScheduler();
    when(profiles.current).thenReturn(profile);
    when(profiles.refresh).thenAnswer((_) async => profile);
    when(scheduler.cancelAll).thenAnswer((_) async {});
    when(auth.signOut).thenAnswer((_) async {});
  });

  tearDown(() {
    queue.dispose();
    DsHaptics.enabled = true;
  });

  Future<void> pump(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
        home: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => SettingsCubit(profiles, scheduler, store, auth)),
            BlocProvider(create: (_) => SyncSectionCubit(queue)),
          ],
          child: const SettingsView(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(target, 200, scrollable: find.byType(Scrollable).first);
    // Bring it fully on screen (not just its first pixel).
    await tester.ensureVisible(target);
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('small phone, 130% text, RTL: grouped sections, no overflow', (tester) async {
    await store.put(SyncQueue.deadBox, 'op_000000000001', {
      'table': 'expenses',
      'action': 'upsert',
      'row': {'id': 'e1'},
      'reason': 'constraint',
      'error': 'check',
      'failed_at': DateTime.utc(2026, 12, 5, 9).toIso8601String(),
    });
    await pump(tester);

    expect(find.text(SettingsStrings.accountSection), findsOneWidget);
    expect(find.text(SettingsStrings.failedWrites(1)), findsOneWidget);
    final list = find.byType(Scrollable).first;
    for (var i = 0; i < 10; i++) {
      expect(tester.takeException(), isNull);
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(find.text(SettingsStrings.signOut), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dead letters can be retried', (tester) async {
    await store.put(SyncQueue.deadBox, 'op_000000000001', {
      'table': 'expenses',
      'action': 'upsert',
      'row': {'id': 'e1'},
      'reason': 'constraint',
      'error': 'check',
      'failed_at': DateTime.utc(2026, 12, 5, 9).toIso8601String(),
    });
    await pump(tester);
    final retry = find.text(SettingsStrings.retry);
    await scrollTo(tester, retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(queue.deadLetterCount, 0);
    expect(queue.pendingCount, 1); // back in the queue (still offline)
    queue.dispose(); // cancel the offline backoff timer before the test ends
  });

  testWidgets('haptics toggle is wired to DsHaptics and persisted', (tester) async {
    await pump(tester);
    final toggle = find.text(SettingsStrings.haptics);
    await scrollTo(tester, toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(DsHaptics.enabled, isFalse);
    expect(SettingsCubit.readHaptics(store), isFalse);
  });

  testWidgets('sign-out flushes first and warns about writes still pending', (tester) async {
    await queue.upsert('days', {'date': '2026-12-05'});
    await pump(tester);
    final button = find.text(SettingsStrings.signOut);
    await scrollTo(tester, button);
    await tester.tap(button);
    // A spinner runs while the queue flushes: pump frames, don't settle.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(find.text(SettingsStrings.signOutPendingBody(1)), findsOneWidget);
    await tester.tap(find.text(SettingsStrings.signOutConfirm));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    verify(auth.signOut).called(1);
    // The unsent write survives sign-out (sent when the same user is back).
    expect(queue.pendingCount, 1);
    queue.dispose(); // cancel the offline backoff timer before the test ends
  });
}
