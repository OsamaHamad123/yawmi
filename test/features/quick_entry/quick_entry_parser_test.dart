import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/quick_entry/domain/quick_entry.dart';
import 'package:yawmi/features/quick_entry/domain/quick_entry_parser.dart';

void main() {
  QuickEntry? p(String s) => QuickEntryParser.parse(s);
  ExpenseEntry egp(double a, ExpenseCategory c, {String? note}) =>
      ExpenseEntry(amount: a, category: c, note: note);
  ExpenseEntry usd(double a, ExpenseCategory c, {String? note}) =>
      ExpenseEntry(amount: a, currency: Currency.usd, category: c, note: note);

  group('expenses', () {
    final cases = <String, QuickEntry>{
      'قهوة ٤٥': egp(45, ExpenseCategory.coffee),
      'قهوه 45': egp(45, ExpenseCategory.coffee),
      '45 coffee': egp(45, ExpenseCategory.coffee),
      'Coffee 45': egp(45, ExpenseCategory.coffee),
      '٤٥ قهوة': egp(45, ExpenseCategory.coffee),
      'القهوة ٤٥ جنيه': egp(45, ExpenseCategory.coffee),
      'شاي ١٠': egp(10, ExpenseCategory.coffee),
      'نسكافيه ٢٥ج': egp(25, ExpenseCategory.coffee),
      'كشري ٦٠': egp(60, ExpenseCategory.food),
      'غدا ١٥٠': egp(150, ExpenseCategory.food),
      'عشا ٢٠٠': egp(200, ExpenseCategory.food),
      'شاورما ٩٠': egp(90, ExpenseCategory.food),
      'منقوشة 30': egp(30, ExpenseCategory.food),
      'lunch 120': egp(120, ExpenseCategory.food),
      'اوبر ٨٥': egp(85, ExpenseCategory.transport),
      'أوبر ٨٥': egp(85, ExpenseCategory.transport),
      'تاكسي ٥٠': egp(50, ExpenseCategory.transport),
      'بنزين ٣٠٠': egp(300, ExpenseCategory.transport),
      'uber 70': egp(70, ExpenseCategory.transport),
      'نتفلكس ١٠ دولار': usd(10, ExpenseCategory.subs),
      r'$12 netflix': usd(12, ExpenseCategory.subs),
      r'12$ spotify': usd(12, ExpenseCategory.subs),
      'اشتراك جيم ٥٠٠': egp(500, ExpenseCategory.subs),
      'هدية للمدام ٤٠٠': egp(400, ExpenseCategory.wife),
      'تيشيرت ٣٥٠': egp(350, ExpenseCategory.clothes),
      'سينما ٢٠٠': egp(200, ExpenseCategory.outing),
      'شاحن ٢٥٠': egp(250, ExpenseCategory.tools),
      'laptop 1.5k': egp(1500, ExpenseCategory.tools),
      'لابتوب ٢٠ الف': egp(20000, ExpenseCategory.tools),
      '1,500 كيبورد': egp(1500, ExpenseCategory.tools),
      'قهوة ٤٥٫٥': egp(45.5, ExpenseCategory.coffee),
      'قهوة ۴۵': egp(45, ExpenseCategory.coffee),
      '45': egp(45, ExpenseCategory.other),
      '50 حلاق': egp(50, ExpenseCategory.other, note: 'حلاق'),
      '20 dollars hamada': usd(20, ExpenseCategory.other, note: 'hamada'),
    };
    cases.forEach((input, want) {
      test(input, () => expect(p(input), want));
    });

    test('zero, negative-looking and absurd amounts are rejected', () {
      expect(p('قهوة ٠'), isNull);
      expect(p('قهوة 99999999'), isNull);
    });
  });

  group('quran', () {
    final cases = <String, QuickEntry>{
      '٥ صفحات': const QuranEntry(5),
      'قرآن ٥': const QuranEntry(5),
      'قران 10': const QuranEntry(10),
      'القرآن ٣': const QuranEntry(3),
      'صفحة': const QuranEntry(1),
      'صفحتين': const QuranEntry(2),
      'quran 4': const QuranEntry(4),
      '7 pages': const QuranEntry(7),
      'وردي ٢٠': const QuranEntry(20),
    };
    cases.forEach((input, want) {
      test(input, () => expect(p(input), want));
    });

    test('more than a mushaf is a typo', () => expect(p('قرآن ٧٠٠'), isNull));
  });

  group('wake', () {
    final cases = <String, QuickEntry>{
      'صحيت ٦': const WakeEntry(EntryTime(6, 0)),
      'صحيت ٦:٣٠': const WakeEntry(EntryTime(6, 30)),
      'صحيت 6.30': const WakeEntry(EntryTime(6, 30)),
      'صحيت ٦ ونص': const WakeEntry(EntryTime(6, 30)),
      'صحيت ٧ وربع': const WakeEntry(EntryTime(7, 15)),
      'صحيت ٧ الا ربع': const WakeEntry(EntryTime(6, 45)),
      'صحيت ١ الضهر م': const WakeEntry(EntryTime(13, 0)),
      'صحيت ١٢ ص': const WakeEntry(EntryTime(0, 0)),
      'woke up 5:45': const WakeEntry(EntryTime(5, 45)),
      'woke 7am': const WakeEntry(EntryTime(7, 0)),
      'صحيت': const WakeEntry(),
      'قمت ٨': const WakeEntry(EntryTime(8, 0)),
    };
    cases.forEach((input, want) {
      test(input, () => expect(p(input), want));
    });

    test('impossible times are rejected', () {
      expect(p('صحيت ٢٥'), isNull);
      expect(p('صحيت ٦:٧٥'), isNull);
    });
  });

  group('sleep', () {
    final cases = <String, QuickEntry>{
      'نمت ١٢': const SleepEntry(EntryTime(0, 0)),
      'نمت ١١': const SleepEntry(EntryTime(23, 0)),
      'نمت ١١ ونص': const SleepEntry(EntryTime(23, 30)),
      'نمت ١': const SleepEntry(EntryTime(1, 0)),
      'نمت ٢:١٥': const SleepEntry(EntryTime(2, 15)),
      'نمت ٩ الصبح': const SleepEntry(EntryTime(9, 0)),
      'slept 11pm': const SleepEntry(EntryTime(23, 0)),
      'نمت': const SleepEntry(),
    };
    cases.forEach((input, want) {
      test(input, () => expect(p(input), want));
    });

    test('a typed bedtime lands on its logical night', () {
      // 07:00 on Dec 7: "نمت ١٢" = 00:00 Dec 7 → Dec 6's row.
      expect(
        QuickEntryParser.sleepDate(const EntryTime(0, 0), DateTime(2026, 12, 7, 7)),
        DateTime(2026, 12, 6),
      );
      // 23:30 on Dec 6: "نمت ١١" = 23:00 tonight.
      expect(
        QuickEntryParser.sleepDate(const EntryTime(23, 0), DateTime(2026, 12, 6, 23, 30)),
        DateTime(2026, 12, 6),
      );
      // 07:00 on Dec 7: "نمت ١١" = 23:00 Dec 6.
      expect(
        QuickEntryParser.sleepDate(const EntryTime(23, 0), DateTime(2026, 12, 7, 7)),
        DateTime(2026, 12, 6),
      );
    });
  });

  group('gym', () {
    for (final s in ['جيم', 'الجيم', 'رحت الجيم', 'تمرين', 'gym', 'Workout']) {
      test(s, () => expect(p(s), const GymEntry()));
    }
  });

  group('prayer', () {
    final cases = <String, QuickEntry>{
      'صليت العصر': const PrayerEntry([Prayer.asr]),
      'صليت الضهر': const PrayerEntry([Prayer.dhuhr]),
      'صليت الظهر والعصر': const PrayerEntry([Prayer.dhuhr, Prayer.asr]),
      'صليت الصبح': const PrayerEntry([Prayer.fajr]),
      'صلّيت المغرب': const PrayerEntry([Prayer.maghrib]),
      'صليت العشاء': const PrayerEntry([Prayer.isha]),
      'المغرب': const PrayerEntry([Prayer.maghrib]),
      'صليت الفجر متأخر': const PrayerEntry([Prayer.fajr], true),
      'prayed asr': const PrayerEntry([Prayer.asr]),
      'صليت': const PrayerEntry(),
    };
    cases.forEach((input, want) {
      test(input, () => expect(p(input), want));
    });
  });

  group('sentences and mixed lines are left to Claude', () {
    for (final s in [
      'had lunch for one hundred twenty pounds and read three pages',
      'read three pages',
      'صرفت ١٢٠ على غدا وقرأت ٣ صفحات',
      'قرآن ٥ وقهوة ٤٥',
      'قهوة ٤٥ وشاي ١٠',
      'صفحتين ٣',
    ]) {
      test('"$s"', () => expect(p(s), isNull));
    }
    test('one-word Quran lines still count', () {
      expect(p('صفحة'), const QuranEntry(1));
      expect(p('ورد'), const QuranEntry(1));
      expect(p('صفحتين'), const QuranEntry(2));
      expect(p('read 3 pages'), const QuranEntry(3));
    });
  });

  group('nothing to save', () {
    for (final s in ['', '   ', 'قهوة', 'hello', '؟']) {
      test('"$s"', () => expect(p(s), isNull));
    }
  });
}
