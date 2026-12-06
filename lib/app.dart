import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/config/demo_mode.dart';
import 'core/di/injection.dart';
import 'core/l10n/strings_ar.dart';
import 'core/router/app_router.dart';
import 'core/router/quick_log.dart';
import 'core/sync/sync_queue.dart';
import 'core/theme/app_theme.dart';
import 'features/ai/ai_injection.dart';
import 'features/app_lock/presentation/app_lock_cubit.dart';
import 'features/app_lock/presentation/app_lock_gate.dart';
import 'features/auth/domain/auth_repository.dart';
import 'features/demo/presentation/demo_badge.dart';
import 'features/onboarding/domain/onboarding_repository.dart';
import 'features/quick_entry/quick_entry_injection.dart';

class YawmiApp extends StatefulWidget {
  const YawmiApp({super.key});

  @override
  State<YawmiApp> createState() => _YawmiAppState();
}

class _YawmiAppState extends State<YawmiApp> with WidgetsBindingObserver {
  late final GoRouter _router = buildRouter(
    auth: sl<AuthRepository>(),
    onboarding: sl<OnboardingRepository>(),
    quickLog: sl<QuickLogRegistry>(),
    pendingQuickLog: sl<PendingQuickLog>(),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    applyClaudeInbox(sl);
    refreshClaudeNotes(sl);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  // Coming back to the app is the best moment to push offline writes.
  // force: skip any backoff wait; the network has likely changed meanwhile.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(sl<SyncQueue>().flush(force: true));
    // Lines Claude read while the app was away (free-text entry).
    applyClaudeInbox(sl);
    // What Claude wrote meanwhile (plan for tomorrow, answers, insights).
    refreshClaudeNotes(sl);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: S.appName,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: _router,
      // Biometric app lock (optional, Settings): covers every route.
      // Demo build: a "تجريبي" badge on every screen.
      builder: (context, child) {
        var app = child!;
        if (DemoMode.enabled) app = DemoBadge(child: app);
        if (sl.isRegistered<AppLockCubit>()) {
          app = AppLockGate(cubit: sl<AppLockCubit>(), child: app);
        }
        return app;
      },
    );
  }
}
