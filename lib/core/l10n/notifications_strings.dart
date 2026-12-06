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

  // 07:30 morning brief (L6): `المهمة: X · يوم جيم · النوم ١١:٠٠`
  /// The main task at its picked time (the ritual's "إمتى؟").
  static const mainTaskTitle = 'هلأ وقت مهمتك';

  static const morningTitle = 'شو مطلوب منك اليوم';
  static const _taskMax = 60;
  static String morningBrief({
    required String? task,
    bool fromClaude = false,
    required int? openTasks,
    required bool gymDay,
    required String sleepAt,
  }) {
    final String first;
    if (task != null && task.isNotEmpty) {
      final short = task.length > _taskMax ? '${task.substring(0, _taskMax).trimRight()}…' : task;
      first = fromClaude ? 'اقتراح Claude: $short' : 'المهمة: $short';
    } else if (openTasks != null && openTasks > 0) {
      first = 'اختار مهمة أساسية من ${arNum(openTasks)} مفتوحة';
    } else {
      first = 'اختار مهمتك الأساسية';
    }
    return [first, if (gymDay) 'يوم جيم' else 'راحة من الجيم', 'النوم $sleepAt'].join(' · ');
  }

  // 21:30 (L3): names what is missing.
  static const logTitle = 'ما سجّلت يومك';
  static const logTitlePartial = 'ناقص شوي من يومك';
  static const logBody = 'دقيقة وحدة: صلاة، قرآن، وبطاقة بكرة';
  static const missingPrayers = 'الصلاة';
  static const missingQuran = 'القرآن';
  static const missingShutdown = 'بطاقة بكرة';
  static String missing(List<String> items) => 'ناقص: ${items.join('، ')}';

  /// Added when a prayer or the Quran is still missing: the way out of a
  /// bad day is the minimum, not giving the day up.
  static const minimumDayLine = 'يوم صعب؟ اليوم الأدنى بيكفي: الصلاة وصفحة';

  // Background buttons on the reminders (wind-down, 21:30 nudge).
  static const sleepNowAction = 'رايح أنام';
  static const quranPageAction = '+صفحة';
  static const prayedLatestAction = 'صلّيت';
  static String prayedNamed(String prayer) => 'صلّيت $prayer';

  // Wind-down
  static const windDownTitle = 'ابدأ تطفي الشاشات';
  static const windDownBody = 'ساعة وبتنام، خفّف الضو والموبايل';

  // Friday
  static const weeklyReviewTitle = 'وقت المراجعة الأسبوعية';
  static const weeklyReviewBody = 'شو زبط هالأسبوع وشو لا؟';
}
