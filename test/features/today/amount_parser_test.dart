import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/today/domain/amount_parser.dart';

void main() {
  test('parses latin and Arabic-Indic digits', () {
    expect(parseAmount('50'), 50);
    expect(parseAmount('٥٠'), 50);
    expect(parseAmount('١٢٫٥'), 12.5);
    expect(parseAmount('12,75'), 12.75);
  });

  test('rejects empty, zero, negative and garbage', () {
    expect(parseAmount(''), isNull);
    expect(parseAmount('0'), isNull);
    expect(parseAmount('-3'), isNull);
    expect(parseAmount('abc'), isNull);
  });
}
