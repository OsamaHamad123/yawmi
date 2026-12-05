import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/l10n/strings_ar.dart';
import '../../notifications/domain/notification_ids.dart';
import '../domain/receivable.dart';
import '../domain/receivable_reminders.dart';
import '../presentation/widgets/money_format.dart';

/// flutter_local_notifications implementation of [ReceivableReminders].
///
/// Kept apart from the notifications feature's scheduler on purpose: it
/// owns only the ids `NotificationIds.receivable*` and its own channel, and
/// never touches the other reminders. It relies on that scheduler's `init`
/// ([ensureReady]) for the plugin + time zone set-up, so the plugin is
/// initialised in one place only.
///
/// Note: the notifications scheduler's `rescheduleAll()` clears *every*
/// pending notification (incl. these). Money re-arms them whenever its
/// data loads or changes, and on app resume (see MoneyPlanCubit / money
/// injection).
class LocalReceivableReminders implements ReceivableReminders {
  LocalReceivableReminders({
    required this.ensureReady,
    DateTime Function()? now,
    FlutterLocalNotificationsPlugin? plugin,
  }) : _now = now ?? DateTime.now,
       _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final Future<void> Function() ensureReady;
  final DateTime Function() _now;
  final FlutterLocalNotificationsPlugin _plugin;

  static const _channelId = 'money';
  static const _icon = '@drawable/ic_stat_daab';
  static const _brand = Color(0xFF3B3F9E);

  static const _channel = AndroidNotificationChannel(
    _channelId,
    MoneyStrings.reminderChannel,
    description: MoneyStrings.reminderChannelDesc,
  );

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      MoneyStrings.reminderChannel,
      channelDescription: MoneyStrings.reminderChannelDesc,
      icon: _icon,
      color: _brand,
    ),
  );

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> sync(List<Receivable> receivables) async {
    if (!_supported) return;
    try {
      await ensureReady();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(_channel);
      for (final p in await _plugin.pendingNotificationRequests()) {
        if (NotificationIds.isReceivable(p.id)) await _plugin.cancel(id: p.id);
      }
      for (final r in ReceivableReminderPlanner.plan(receivables, _now())) {
        final amount = MoneyFormat.amount(
          r.receivable.amount,
          r.receivable.currency,
        );
        await _plugin.zonedSchedule(
          id: NotificationIds.receivable(r.slot),
          scheduledDate: tz.TZDateTime.from(r.at, tz.local),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: r.kind == ReceivableReminderKind.due
              ? MoneyStrings.reminderDueTitle(r.receivable.fromWhom)
              : MoneyStrings.reminderFollowTitle(r.receivable.fromWhom),
          body: MoneyStrings.reminderBody(amount),
        );
      }
    } catch (e) {
      // Reminders are a nice-to-have: never break Money over them.
      debugPrint('Receivable reminders failed: $e');
    }
  }
}
