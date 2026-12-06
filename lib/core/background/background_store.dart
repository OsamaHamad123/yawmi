import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../storage/local_store.dart';
import '../time/day_boundary_prefs.dart';

/// Opens the Hive cache inside a background isolate, runs one job, closes it.
///
/// - Plugins: background engines don't run `main`, so Dart-registered
///   plugins (path_provider, used by `Hive.initFlutter`) must be registered
///   by hand with [DartPluginRegistrant.ensureInitialized].
/// - Jobs are serialized: the notification-action engine is reused for
///   later taps, and two overlapping open/close cycles would race.
/// - Boxes are closed after every job so a UI isolate started later reads
///   fresh files.
///
/// Only call this after [MainIsolateBridge.send] returned false (app not
/// running), see that class for why.
abstract final class BackgroundStore {
  static Future<void> _queue = Future.value();

  static Future<T> run<T>(Future<T> Function(LocalStore store) job) {
    final result = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        WidgetsFlutterBinding.ensureInitialized();
        DartPluginRegistrant.ensureInitialized();
        final store = LocalStore();
        await store.init();
        // Background engines don't run main: apply the user's day boundary.
        DayBoundaryPrefs.apply(store);
        try {
          result.complete(await job(store));
        } finally {
          await Hive.close();
        }
      } catch (e, st) {
        if (!result.isCompleted) result.completeError(e, st);
      }
    });
    return result.future;
  }
}
