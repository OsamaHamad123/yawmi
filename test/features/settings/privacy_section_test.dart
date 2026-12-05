import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/account/domain/account_repository.dart';
import 'package:yawmi/features/account/presentation/delete_account_cubit.dart';
import 'package:yawmi/features/app_lock/domain/biometric_gate.dart';
import 'package:yawmi/features/app_lock/presentation/app_lock_cubit.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/backup/domain/backup_service.dart';
import 'package:yawmi/features/backup/presentation/backup_cubit.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/settings/presentation/widgets/privacy_section.dart';

class _MockAccount extends Mock implements AccountRepository {}

class _MockAuth extends Mock implements AuthRepository {}

class _MockBackup extends Mock implements BackupService {}

class _NoBiometrics implements BiometricGate {
  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> authenticate(String reason) async => false;
}

/// In-memory: Hive file IO never completes inside testWidgets' fake async.
class _MemStore extends LocalStore {
  final _boxes = <String, Map<String, Map<String, dynamic>>>{};
  Map<String, Map<String, dynamic>> _b(String box) =>
      _boxes.putIfAbsent(box, () => {});

  @override
  Map<String, dynamic>? get(String box, String key) => _b(box)[key];
  @override
  Iterable<String> keys(String box) => _b(box).keys.toList();
  @override
  Future<void> put(String box, String key, Map<String, dynamic> value) async =>
      _b(box)[key] = value;
  @override
  Future<void> clearAll({Set<String> keep = const {}}) async {
    for (final e in _boxes.entries) {
      if (!keep.contains(e.key)) e.value.clear();
    }
  }
}

void main() {
  late _MockAccount account;

  setUp(() {
    account = _MockAccount();
    final store = _MemStore();
    sl
      ..registerSingleton<AppLockCubit>(AppLockCubit(store, _NoBiometrics()))
      ..registerFactory<BackupCubit>(() => BackupCubit(_MockBackup()))
      ..registerFactory<DeleteAccountCubit>(
        () => DeleteAccountCubit(
          account,
          _MockAuth(),
          store,
          NoopNotificationScheduler(),
        ),
      );
  });

  tearDown(() async => sl.reset());

  Future<void> pump(WidgetTester tester, {required bool dark}) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Scaffold(
          body: SingleChildScrollView(child: PrivacySection()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final dark in [false, true]) {
    testWidgets(
      'rows render (${dark ? 'dark' : 'light'}), touch targets >= 48dp',
      (tester) async {
        await pump(tester, dark: dark);
        expect(tester.takeException(), isNull);
        for (final t in [
          SettingsStrings.appLock,
          SettingsStrings.backup,
          SettingsStrings.restore,
          SettingsStrings.deleteAccount,
        ]) {
          expect(find.text(t), findsOneWidget);
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      },
    );
  }

  testWidgets('no biometrics: the toggle stays off and says why', (
    tester,
  ) async {
    await pump(tester, dark: false);
    await tester.tap(find.text(SettingsStrings.appLock));
    await tester.pumpAndSettle();
    expect(find.text(SettingsStrings.appLockUnavailable), findsOneWidget);
    expect(sl<AppLockCubit>().state.enabled, isFalse);
  });

  testWidgets('delete stays disabled until the word is typed', (tester) async {
    when(account.deleteAccount).thenAnswer((_) async {});
    await pump(tester, dark: false);
    await tester.tap(find.text(SettingsStrings.deleteAccount));
    await tester.pumpAndSettle();

    final confirm = find.widgetWithText(
      DsButton,
      SettingsStrings.deleteAccountConfirm,
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    verifyNever(account.deleteAccount);

    await tester.enterText(
      find.byType(TextField),
      SettingsStrings.deleteAccountConfirmWord,
    );
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    verify(account.deleteAccount).called(1);
  });
}
