import 'digits.dart';
import 'plural.dart';

/// The nightly 30-second catch-up (UX audit wave C).
abstract final class CatchUpStrings {
  static const title = 'تعويض اليوم';
  static const close = 'سكّر';
  static const back = 'رجوع';
  static String progress(int at, int of) => '${arNum(at)} من ${arNum(of)}';
  static const swipeHint = 'اسحب يمين = أيوه · شمال = لا · فوق = متأخرة';
  static const swipeHintNoLate = 'اسحب يمين = أيوه · شمال = لا';

  // Prayer card
  static String prayerQuestion(String prayer) => 'صلّيت $prayer؟';
  static const prayerOnTime = 'بوقتها';
  static const prayerLate = 'متأخرة';
  static const prayerMissed = 'فاتتني';

  // Quran card
  static const quranQuestion = 'قرأت قرآن اليوم؟';
  static String quranUsual(int pages) => 'عادتي: ${ArNouns.page.count(pages)}';
  static const quranNone = 'ولا صفحة';

  // Gym card
  static const gymQuestion = 'يوم جيم. رحت؟';
  static const gymYes = 'رحت';
  static const gymNo = 'ما رحتش';

  // Wake card
  static const wakeQuestion = 'إمتى صحيت اليوم؟';
  static String wakeUsual(String time) => 'زي العادة: $time';
  static const wakeOther = 'وقت تاني';
  static const wakeSkip = 'مش فاكر';

  // Main task card
  static const taskQuestion = 'خلّصت مهمة اليوم؟';
  static const taskYes = 'خلصتها';
  static const taskNo = 'لسه';

  // Done
  static const doneTitle = 'خلصنا ✓';
  static String doneSaved(int n) => 'سجّلت ${arNum(n)} ${n == 1 ? 'حاجة' : 'حاجات'}';
  static const doneNothing = 'كل شي مسجّل. يومك كامل.';
  static const doneNext = 'كمّل: سكّر يومك';
  static const doneLater = 'خلاص لليوم';

  /// The evening ritual's entry point to the catch-up.
  static const fromRitual = 'سجّل اللي فاتك (٣٠ ثانية)';
}
