import '../../../core/models/money_enums.dart';
import '../../../core/utils/dates.dart';
import 'work_client.dart';
import 'work_session.dart';

/// What one client is owed: unbilled time and its value.
class ClientBalance {
  const ClientBalance({required this.client, required this.unbilledMinutes});

  final WorkClient client;
  final int unbilledMinutes;

  /// Null when the client has no rate.
  double? get owed => client.hourlyRate == null ? null : client.hourlyRate! * unbilledMinutes / 60;

  Currency get currency => client.currency;
}

/// Pure sums over the sessions (no I/O, easy to test).
abstract final class WorkSummary {
  static List<ClientBalance> balances(List<WorkClient> clients, List<WorkSession> sessions) => [
    for (final c in clients)
      if (c.active)
        ClientBalance(
          client: c,
          unbilledMinutes: sessions
              .where((s) => s.clientId == c.id && !s.billed)
              .fold(0, (sum, s) => sum + s.minutes),
        ),
  ];

  static int minutesOn(List<WorkSession> sessions, DateTime day) {
    final key = Dates.key(day);
    return sessions.where((s) => Dates.key(s.date) == key).fold(0, (sum, s) => sum + s.minutes);
  }

  /// Unbilled money in USD ([rate] = EGP per USD); clients without a rate
  /// count as 0.
  static double owedUsd(List<ClientBalance> balances, double rate) => balances.fold(0, (sum, b) {
    final owed = b.owed ?? 0;
    return sum + (b.currency == Currency.usd ? owed : (rate > 0 ? owed / rate : 0));
  });

  /// The client to ask about at 21:30 ("اشتغلت على X اليوم؟"): the first
  /// active one when nothing was logged on [day] and no timer runs.
  static String? unloggedClient(
    List<WorkClient> clients,
    List<WorkSession> sessions, {
    required DateTime day,
    bool timerRunning = false,
  }) {
    if (timerRunning || minutesOn(sessions, day) > 0) return null;
    for (final c in clients) {
      if (c.active) return c.name;
    }
    return null;
  }

  /// The longest a timer counts: a timer left running past this was almost
  /// surely forgotten, so a stop saves this much and says so.
  static const timerCapMinutes = 8 * 60;

  /// Minutes between [start] and [end], clamped to a valid session
  /// (at least 1, at most a day).
  static int timerMinutes(DateTime start, DateTime end) =>
      end.difference(start).inMinutes.clamp(1, timerCapMinutes);
}
