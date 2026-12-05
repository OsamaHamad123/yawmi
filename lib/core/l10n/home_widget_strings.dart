import 'digits.dart';

/// Arabic strings the Dart side writes into the home-screen widget payload.
///
/// Static widget chrome (the picker description, "مصروف", TalkBack labels)
/// lives in `android/app/src/main/res/values/widget_strings.xml`, because
/// Android reads it without running Dart. Everything that contains a number
/// is built here so it goes through [arNum].
abstract final class HomeWidgetStrings {
  static const fajr = 'الفجر';
  static const dhuhr = 'الظهر';
  static const asr = 'العصر';
  static const maghrib = 'المغرب';
  static const isha = 'العشاء';

  /// Header of the large widget: "دأب · السبت".
  static String title(int weekday) => 'دأب · ${_weekdays[weekday - 1]}';

  // DateTime.weekday: 1 = Monday … 7 = Sunday. A table instead of
  // DateFormat('EEEE', 'ar') because the widget payload is also patched from
  // background isolates where the `ar` date symbols aren't loaded.
  static const _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  /// "٢/٥", or "٥/٥ ✓" when the day's prayers are all logged.
  static String prayersDone(int done, int total) =>
      done >= total ? '${arNum('$total/$total')} ✓' : arNum('$done/$total');

  /// "+١ صفحة" or "+١ صفحة · ٣" with today's count.
  static String quranButton(int pages) =>
      pages <= 0 ? '+١ صفحة' : '+١ صفحة · ${arNum(pages)}';

  /// "جيم" / "جيم ✓".
  static String gymButton({required bool done}) => done ? 'جيم ✓' : 'جيم';

  /// 12-hour `h:mm`, Arabic-Indic digits, no ص/م (the prayer name says it).
  static String clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return arNum('$h:${t.minute.toString().padLeft(2, '0')}');
  }
}
