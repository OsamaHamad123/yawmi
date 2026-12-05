import 'package:flutter/foundation.dart';

import '../../notifications/background/notifications_background.dart';
import '../../notifications/domain/prayer_action.dart';
import '../data/home_widget_gateway.dart';
import '../domain/widget_actions.dart';

/// Taps on the widget's prayer buttons, run by `home_widget` in a
/// background engine (WorkManager), whether or not the app is open.
///
/// Logging reuses the notification "صلّيت ✓" path: hand the mark to the
/// running app over MainIsolateBridge, or write the Hive cache and let the
/// app sync it on next start. So the widget adds no new write path.
@pragma('vm:entry-point')
Future<void> onHomeWidgetAction(Uri? uri) async {
  final mark = WidgetActions.parsePrayer(uri);
  if (mark == null) return;
  try {
    await markPrayerFromBackground(mark);
  } catch (e) {
    debugPrint('Widget prayer mark failed: $e');
    return; // Don't show a check for something that wasn't saved.
  }
  await HomeWidgetBackground.showPrayerMarked(mark);
}

abstract final class HomeWidgetBackground {
  /// Ticks [mark] in the stored widget payload and redraws, without
  /// rebuilding it (prayer times need the profile, not available here).
  /// Safe from any isolate; never throws.
  static Future<void> showPrayerMarked(
    PrayerMark mark, {
    HomeWidgetGateway gateway = const HomeWidgetGateway(),
  }) async {
    if (!gateway.supported) return;
    try {
      final snapshot = await gateway.read();
      if (snapshot == null) return;
      await gateway.write(HomeWidgetGateway.encode(snapshot.markPrayer(mark.date, mark.prayer)));
    } catch (e) {
      // e.g. MissingPluginException in an engine without home_widget.
      debugPrint('Widget redraw after prayer mark failed: $e');
    }
  }
}
