import 'digits.dart';

/// Arabic strings for the first-run onboarding (docs/redesign/03-ux-screens.md §4.1).
abstract final class OnboardingStrings {
  static const skip = 'تخطّي';
  static const next = 'التالي';
  static const back = 'رجوع';

  // O1 · ترحيب
  static const welcomeTitle = 'دأب';
  static const welcomeTagline = 'يومك كله بضغطة. سجّل وامشِ.';
  static const welcomeBullets = [
    'الصلاة والعادات بثانية',
    'مهام هالأسبوع بس، مش السنة كلها',
    'فلوسك وين راحت',
  ];
  static const welcomeCta = 'يلّا نبلّش';

  // O3 · بداية البرنامج
  static const startTitle = 'إمتى بدك تبلّش؟';
  static const startSubtitle = 'الأسابيع بتبلّش يوم الأحد، والخطة بتتوزع على هالأساس.';
  static const startOther = 'تاريخ تاني…';
  static const startNextSunday = 'الأحد الجاي';
  static const startSundayAfter = 'الأحد اللي بعده';
  static const startChosen = 'اللي اخترته';
  static String startPreview(int week, int phase) =>
      'معاينة: الأسبوع ${arNum(week)} · المرحلة ${arNum(phase)}';

  // O4 · المدينة
  static const cityTitle = 'وين ساكن؟';
  static const citySubtitle = 'عشان أوقات الصلاة تطلع مضبوطة';
  static const cityMethod = 'طريقة الحساب: الهيئة المصرية';

  // Targets
  static const targetsTitle = 'شو هدفك؟';
  static const targetsSubtitle = 'أرقام بسيطة تبلّش فيها، بتغيّرها بعدين';
  static const targetQuran = 'صفحات قرآن باليوم';
  static const targetGym = 'أيام جيم بالأسبوع';
  static const targetSleep = 'وقت النوم';

  // Settings → "أهدافي" (same targets, editable after onboarding)
  static const goalsSection = 'أهدافي';
  static const goalQuranValue = 'صفحات باليوم';
  static String quranPerDay(int n) => '${arNum(n)} باليوم';
  static const goalGymDays = 'أيام الجيم';
  static const goalGymHint = 'اختار الأيام نفسها، مش بس العدد';
  static const goalNoGym = 'ولا يوم';
  static String gymDaysValue(int n) => '${arNum(n)} بالأسبوع';
  static const goalsHint = 'شاشة اليوم والتنبيهات بتمشي على هالأرقام';

  /// Sunday-first, `DateTime.weekday` order for the picker.
  static const gymPickerDays = [
    (DateTime.sunday, 'أحد'),
    (DateTime.monday, 'اثنين'),
    (DateTime.tuesday, 'ثلاثاء'),
    (DateTime.wednesday, 'أربعاء'),
    (DateTime.thursday, 'خميس'),
    (DateTime.friday, 'جمعة'),
    (DateTime.saturday, 'سبت'),
  ];

  // O5 · إذن التنبيهات
  static const notifTitle = 'خلّيني أذكّرك';
  static const notifPreviewTitle = 'الظهر أذّن';
  static const notifPreviewDone = 'صلّيت';
  static const notifPreviewLater = 'بعد ١٠ د';
  static const notifBullets = [
    'وقت كل صلاة، وتسجّل من الإشعار',
    'تذكير بالليل إذا نسيت تسجّل',
    'وقت تطفي الشاشات',
    'مراجعة الجمعة',
  ];
  static const notifControlLater = 'كلهم بتتحكم فيهم بعدين من الإعدادات';
  static const notifEnable = 'فعّل التنبيهات';
  static const notifNotNow = 'مش هلأ';
  static const notifGranted = 'التنبيهات مفعّلة ✓';
  static const notifDenied = 'التنبيهات طافية. بتقدر تفعّلها بعدين من الإعدادات';

  // O6 · جاهز
  static const doneTitle = 'يومك جاهز';
  static const doneSubtitle = 'كل شي محفوظ. بتقدر تغيّره من الإعدادات';
  static const doneCta = 'فوت على يومك';
  static String doneStart(String date) => 'البرنامج بيبلّش $date';
  static const saveFailed = 'ما انحفظ كل شي، رح نجرّب لما يرجع النت';

  static const _months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// `٦ ديسمبر ٢٠٢٦`.
  static String date(DateTime d) => '${arNum(d.day)} ${_months[d.month - 1]} ${arNum(d.year)}';

  /// `٢٣:٠٠` from minutes after midnight.
  static String time(int minutes) {
    final h = (minutes ~/ 60) % 24;
    final m = minutes % 60;
    return arNum('${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}');
  }

  static String stepOf(int step, int total) => 'الخطوة ${arNum(step)} من ${arNum(total)}';
}
