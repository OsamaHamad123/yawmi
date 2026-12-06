import '../../../core/models/income.dart';
import '../../../core/models/money_enums.dart';
import '../../../core/storage/local_store.dart';

/// The plan's north star made visible: income earned this month against a
/// monthly target in dollars. Pure math + a device-only target.
abstract final class IncomeGoal {
  /// Settings key of the monthly target (whole dollars; absent = not set).
  static const key = 'money.income_goal_usd';

  static int? read(LocalStore store) => int.tryParse(store.getString(key) ?? '');

  static Future<void> write(LocalStore store, int? usd) async {
    if (usd == null || usd <= 0) return store.delete('settings', key);
    await store.setString(key, '$usd');
  }

  /// This month's income in dollars: EGP converted with [usdEgpRate];
  /// without a rate, EGP income can't be counted and is left out.
  static double earnedUsd(Iterable<Income> income, double? usdEgpRate) {
    var sum = 0.0;
    for (final i in income) {
      if (i.currency == Currency.usd) {
        sum += i.amount;
      } else if (usdEgpRate != null && usdEgpRate > 0) {
        sum += i.amount / usdEgpRate;
      }
    }
    return sum;
  }
}
