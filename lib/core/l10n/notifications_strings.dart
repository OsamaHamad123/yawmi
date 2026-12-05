import 'digits.dart';

/// Arabic strings for the notifications feature.
abstract final class NotificationsStrings {
  static const title = 'التنبيهات';

  // Android channels (shown in the system notification settings).
  static const prayersChannel = 'مواعيد الصلاة';
  static const prayersChannelDesc = 'تنبيه عند كل صلاة';
  static const remindersChannel = 'تذكيرات يومية';
  static const remindersChannelDesc = 'خطة اليوم، تسجيل اليوم، النوم والمراجعة';

  // Prayer reminders.
  static const fajr = 'الفجر';
  static const dhuhr = 'الظهر';
  static const asr = 'العصر';
  static const maghrib = 'المغرب';
  static const isha = 'العشاء';
  /// `الظهر أذّن`
  static String prayerTitle(String prayer) => '$prayer أذّن';

  /// `١١:٤٧ · العصر ٢:٣٦` (times already formatted, see [clock]).
  static String prayerBody(String at, String nextPrayer, String nextAt) =>
      '$at · $nextPrayer $nextAt';

  /// 12-hour `h:mm` in Arabic-Indic digits, no AM/PM (the prayer says it).
  static String clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return arNum('$h:${t.minute.toString().padLeft(2, '0')}');
  }

  // "صلّيت ✓" action on the prayer notification.
  static const prayedAction = 'صلّيت ✓';
  static const prayedFailedBody = 'ما قدرنا نسجّل، افتح التطبيق';

  // 07:30
  static const morningTitle = 'شو مطلوب منك اليوم';
  static String morningBody(int open) => open == 0
      ? 'ما في شي مفتوح هالأسبوع، يومك حلو'
      : 'عندك ${arNum(open)} ${open == 1 ? 'مهمة مفتوحة' : 'مهام مفتوحة'} هالأسبوع';
  static const morningBodyGeneric = 'افتح هالأسبوع وشوف شو باقي';

  // 21:30
  static const logTitle = 'ما سجّلت يومك';
  static const logBody = 'دقيقة وحدة: صلاة، قرآن، نوم';

  // Wind-down
  static const windDownTitle = 'ابدأ تطفي الشاشات';
  static const windDownBody = 'ساعة وبتنام، خفّف الضو والموبايل';

  // Friday
  static const weeklyReviewTitle = 'وقت المراجعة الأسبوعية';
  static const weeklyReviewBody = 'شو زبط هالأسبوع وشو لا؟';
}
