import 'package:flutter/foundation.dart';

import '../../notifications/background/notifications_background.dart';
import '../../notifications/domain/day_action.dart';
import '../../notifications/domain/prayer_action.dart';
import '../data/home_widget_gateway.dart';
import '../domain/widget_actions.dart';

/// Taps on the widget's buttons (prayers, +1 page, gym), run by
/// `home_widget` in a background engine (WorkManager), whether or not the
/// app is open.
///
/// Logging reuses the notification "صلّيت ✓" path: hand the action to the
/// running app over MainIsolateBridge, or write the Hive cache and let the
/// app sync it on next start. So the widget adds no new write path.
@pragma('vm:entry-point')
Future<void> onHomeWidgetAction(Uri? uri) async {
  final action = WidgetActions.parse(uri);
  if (action == null) return;
  final DayAction? done;
  try {
    if (action is PrayerDone) {
      await markPrayerFromBackground(action.mark);
      done = action;
    } else {
      // Settled when we wrote the cache. When the running app took it, an
      // unsettled "+1 page" comes back: the app redraws the widget itself
      // (Today reloads the day, HomeWidgetSync follows), so it's skipped.
      done = await applyDayActionFromBackground(action);
    }
  } catch (e) {
    debugPrint('Widget action failed: $e');
    return; // Don't show a check for something that wasn't saved.
  }
  if (done != null) await HomeWidgetBackground.showDayAction(done);
}

abstract final class HomeWidgetBackground {
  /// Ticks [mark] in the stored widget payload and redraws, without
  /// rebuilding it (prayer times need the profile, not available here).
  /// Safe from any isolate; never throws.
  static Future<void> showPrayerMarked(
    PrayerMark mark, {
    HomeWidgetGateway gateway = const HomeWidgetGateway(),
  }) => showDayAction(PrayerDone(mark), gateway: gateway);

  /// Draws a settled [action] (prayer, Quran pages, gym) on the stored
  /// widget payload and redraws; anything else changes nothing.
  static Future<void> showDayAction(
    DayAction action, {
    HomeWidgetGateway gateway = const HomeWidgetGateway(),
  }) async {
    if (!gateway.supported) return;
    try {
      final snapshot = await gateway.read();
      if (snapshot == null) return;
      await gateway.write(HomeWidgetGateway.encode(snapshot.apply(action)));
    } catch (e) {
      // e.g. MissingPluginException in an engine without home_widget.
      debugPrint('Widget redraw after a background log failed: $e');
    }
  }
}
