import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/plural.dart';
import 'package:yawmi/core/l10n/today_strings.dart';
import 'package:yawmi/features/today/presentation/widgets/balanced_rows.dart';

void main() {
  group('ArNoun', () {
    const page = ArNouns.page;

    test('count() picks the right form', () {
      expect(page.count(0), '٠ صفحات');
      expect(page.count(1), 'صفحة وحدة');
      expect(page.count(2), 'صفحتين');
      expect(page.count(3), '٣ صفحات');
      expect(page.count(10), '١٠ صفحات');
      expect(page.count(11), '١١ صفحة');
      expect(page.count(99), '٩٩ صفحة');
      expect(page.count(100), '١٠٠ صفحة');
      expect(page.count(103), '١٠٣ صفحات');
      expect(ArNouns.expense.count(1), 'مصروف واحد');
    });

    test('unit() never repeats the dual after a numeral', () {
      expect(page.unit(1), 'صفحة');
      expect(page.unit(2), 'صفحات');
      expect(page.unit(5), 'صفحات');
      expect(page.unit(12), 'صفحة');
    });
  });

  test('NowCard durations are short Arabic', () {
    expect(TodayStrings.duration(const Duration(minutes: 12)), '١٢ د');
    expect(TodayStrings.duration(const Duration(seconds: 20)), '١ د');
    expect(TodayStrings.duration(const Duration(hours: 1, minutes: 10)), 'ساعة و١٠ د');
    expect(TodayStrings.duration(const Duration(hours: 2)), 'ساعتين');
    expect(TodayStrings.duration(const Duration(hours: 3, minutes: 5)), '٣ ساعات و٥ د');
  });

  test('BalancedRows never leaves a lonely tile', () {
    expect(BalancedRows.split(3, 3), [3]);
    expect(BalancedRows.split(4, 3), [2, 2]);
    expect(BalancedRows.split(5, 3), [3, 2]);
    expect(BalancedRows.split(6, 3), [3, 3]);
    expect(BalancedRows.split(7, 3), [3, 2, 2]);
    expect(BalancedRows.split(5, 2), [2, 2, 1]);
    expect(BalancedRows.split(0, 3), isEmpty);
  });
}
