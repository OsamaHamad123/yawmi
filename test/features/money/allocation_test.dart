import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/money/domain/allocation.dart';
import 'package:yawmi/features/money/domain/money_calculator.dart';

Income _income(double amount, Currency c, {Map<String, double>? allocation}) =>
    Income(
      id: '$amount-${c.name}',
      userId: 'u',
      date: DateTime(2026, 12, 3),
      createdAt: DateTime(2026, 12, 3),
      amount: amount,
      currency: c,
      source: IncomeSource.ownClient,
      allocation: allocation,
    );

void main() {
  group('AllocationMath.split', () {
    test(
      'roadmap example: \$2,000 → 15% / 10% / 3%, the rest to the vault',
      () {
        final parts = AllocationMath.split(2000, AllocationSettings.defaults);
        expect(parts, {
          Envelope.savings: 300.0,
          Envelope.debt: 200.0,
          Envelope.work: 60.0,
          Envelope.vault: 1440.0,
        });
      },
    );

    test('parts are rounded to cents and always add up to the amount', () {
      const settings = AllocationSettings({
        Envelope.savings: 33,
        Envelope.debt: 33,
        Envelope.work: 33,
      });
      final parts = AllocationMath.split(100.01, settings);
      final sum = parts.values.fold<double>(0, (a, b) => a + b);
      expect((sum * 100).round(), 10001);
      expect(parts[Envelope.savings], 33.0);
    });

    test('zero-percent envelopes are left out; 100% leaves no vault', () {
      const all = AllocationSettings({Envelope.savings: 100});
      expect(AllocationMath.split(50, all), {Envelope.savings: 50.0});
      expect(AllocationSettings.defaults.isOff, isFalse);
      expect(const AllocationSettings({}).isOff, isTrue);
    });
  });

  group('AllocationSettings', () {
    test('json round trip; vault is always the remainder', () {
      const s = AllocationSettings({
        Envelope.savings: 25,
        Envelope.debt: 0,
        Envelope.work: 5,
      });
      final back = AllocationSettings.fromJson(s.toJson());
      expect(back, s);
      expect(back.percentOf(Envelope.vault), 70);
    });

    test('over 100% is invalid and falls back to the defaults when read', () {
      const s = AllocationSettings({Envelope.savings: 80, Envelope.debt: 30});
      expect(s.isValid, isFalse);
      expect(
        AllocationSettings.fromJson(s.toJson()),
        AllocationSettings.defaults,
      );
    });
  });

  test(
    'month totals per envelope keep currencies apart; unsplit is counted',
    () {
      final totals = AllocationMath.totals([
        _income(500, Currency.usd, allocation: {'savings': 75, 'vault': 425}),
        _income(1000, Currency.egp, allocation: {'savings': 150, 'vault': 850}),
        _income(90, Currency.usd),
      ]);
      expect(
        totals[Envelope.savings],
        const CurrencyAmounts(egp: 150, usd: 75),
      );
      expect(totals[Envelope.vault], const CurrencyAmounts(egp: 850, usd: 425));
      expect(totals.containsKey(Envelope.debt), isFalse);
      expect(
        AllocationMath.unsplit([
          _income(1, Currency.usd),
          _income(2, Currency.usd, allocation: {}),
        ]),
        1,
      );
    },
  );
}
