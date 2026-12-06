import 'digits.dart';
import 'plural.dart';

/// One-line entry in the (+) sheet (UX audit wave C).
abstract final class QuickEntryStrings {
  static const fieldLabel = 'اكتب بسطر';
  static const fieldHint = 'قهوة ٤٥ · ٥ صفحات · صحيت ٦';
  static const fieldSemantics = 'سجّل بكتابة سطر قصير';
  static const save = 'احفظ';
  static const notUnderstood = 'مش فاهم. جرّب: قهوة ٤٥ · قرآن ٥ · صحيت ٦:٣٠ · صليت العصر';
  static const previewPrefix = 'هينحفظ: ';

  // Lines the device can't read go to Claude (AI track, step 2).
  static const askClaude = 'خلّي Claude يفهمها';
  static const askClaudeSemantics = 'ابعت السطر لـ Claude يفهمه ويسجّله';
  static const claudeReading = 'Claude عم يقرأ السطر…';
  static const claudeNothing = 'Claude ما لقى إشي يتسجّل بهالسطر';
  static const claudeFailed = 'ما قدرنا نوصل لـ Claude هلأ. جرّب: قهوة ٤٥ · قرآن ٥';

  static String expense(String money, String category) => 'مصروف $money · $category';
  static String quran(int pages) => 'قرآن +${ArNouns.page.count(pages)}';
  static String wakeAt(String time) => 'صحيت الساعة $time';
  static const wakeNow = 'صحيت هلأ';
  static String sleepAt(String time) => 'نمت الساعة $time';
  static const sleepNow = 'رايح أنام هلأ';
  static const gym = 'رحت الجيم ✓';
  static String prayed(String names) => 'صلّيت $names';
  static String prayedLate(String names) => 'صلّيت $names (متأخرة)';
  static const prayedCurrent = 'صلّيت الصلاة اللي وقتها هلأ';
  static const and = ' و';

  /// "٦:٣٠ ص" / "١١:٠٠ م".
  static String clock(int hour, int minute) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final suffix = hour < 12 ? 'ص' : 'م';
    return '${arNum('$h:${minute.toString().padLeft(2, '0')}')} $suffix';
  }

  static String savedQuran(int total) => 'القرآن اليوم: ${ArNouns.page.count(total)}';
  static String savedPrayers(String names) => 'انسجلت $names ✓';
}
