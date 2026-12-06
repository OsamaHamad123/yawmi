import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/money/presentation/widgets/money_format.dart';

void main() {
  final gap = String.fromCharCode(0x202F);

  test('below 10,000: no separator at all', () {
    expect(MoneyFormat.number(9850), '٩٨٥٠');
    expect(MoneyFormat.egp(1200), '١٢٠٠ ج.م');
  });

  test('from 10,000: a thin gap, never the ٬ that looks like ٫', () {
    expect(MoneyFormat.egp(12500), '١٢$gap٥٠٠ ج.م');
    expect(MoneyFormat.number(1250000), '١$gap٢٥٠$gap٠٠٠');
    expect(MoneyFormat.egp(12500), isNot(contains('٬')));
  });

  test('pounds are whole, dollars keep cents with ٫', () {
    expect(MoneyFormat.amount(45.5, Currency.egp), '٤٦ ج.م');
    expect(MoneyFormat.amount(12.5, Currency.usd), contains('١٢٫٥'));
    expect(MoneyFormat.number(50.25), '٥٠٫٢٥');
  });
}
