import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection.dart';
import 'core/l10n/strings_ar.dart';
import 'core/router/app_router.dart';
import 'core/sync/sync_queue.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/domain/auth_repository.dart';

class YawmiApp extends StatefulWidget {
  const YawmiApp({super.key});

  @override
  State<YawmiApp> createState() => _YawmiAppState();
}

class _YawmiAppState extends State<YawmiApp> with WidgetsBindingObserver {
  late final GoRouter _router = buildRouter(sl<AuthRepository>());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  // Coming back to the app is the best moment to push offline writes.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(sl<SyncQueue>().flush());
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
    );
  }
}
