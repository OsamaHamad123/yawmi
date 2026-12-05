import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../domain/widget_snapshot.dart';

/// The only place that talks to the `home_widget` plugin.
///
/// Storage is one JSON string under [payloadKey] in the plugin's
/// SharedPreferences ("HomeWidgetPreferences"); the Kotlin providers in
/// `android/app/src/main/kotlin/.../widget/` parse it with org.json.
class HomeWidgetGateway {
  const HomeWidgetGateway();

  static const payloadKey = 'daab.widget.payload';

  /// Fully-qualified AppWidgetProvider classes (one per widget size).
  static const providers = [
    'com.osamahamad.yawmi.widget.DaabSmallWidget',
    'com.osamahamad.yawmi.widget.DaabMediumWidget',
    'com.osamahamad.yawmi.widget.DaabLargeWidget',
  ];

  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<WidgetSnapshot?> read() async {
    final raw = await HomeWidget.getWidgetData<String>(payloadKey);
    if (raw == null) return null;
    try {
      return WidgetSnapshot.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  /// Writes [encoded] (see [encode]) and redraws every widget size.
  Future<void> write(String encoded) async {
    await HomeWidget.saveWidgetData<String>(payloadKey, encoded);
    for (final p in providers) {
      await HomeWidget.updateWidget(qualifiedAndroidName: p);
    }
  }

  /// Asks Android to redraw the widgets at [times] (next prayer / new day).
  /// Inexact alarms (no exact-alarm permission): a few minutes late at worst.
  Future<void> scheduleRedraws(List<DateTime> times) async {
    for (final p in providers) {
      await HomeWidget.scheduleWidgetUpdates(times, qualifiedAndroidName: p);
    }
  }

  Future<void> registerInteractivity(FutureOr<void> Function(Uri?) callback) =>
      HomeWidget.registerInteractivityCallback(callback);

  static String encode(WidgetSnapshot snapshot) => jsonEncode(snapshot.toJson());
}
