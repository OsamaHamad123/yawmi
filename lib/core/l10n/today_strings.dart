import 'digits.dart';
import 'plural.dart';

/// Arabic strings for the today feature (UX 03 §10 copy deck).
/// One dialect: short, Levantine/Egyptian-friendly ("هلأ", "لسا", "صلّيت").
abstract final class TodayStrings {
  static const title = 'اليوم';

  // Header
  static const previousDay = 'اليوم اللي قبل';
  static const nextDay = 'اليوم اللي بعد';
  static const account = 'الحساب والإعدادات';
  static String weekPhase(int week, int phase) =>
      'الأسبوع ${arNum(week)} · المرحلة ${arNum(phase)}';
  static const beforeStart = 'البرنامج بيبلّش الأحد';
  static String editingPast(String date) => 'عم تعدّل يوم $date';
  static const backToToday = 'ارجع لليوم';

  // Prayers
  static const prayersTitle = 'الصلاة';
  static const fajr = 'الفجر';
  static const dhuhr = 'الظهر';
  static const asr = 'العصر';
  static const maghrib = 'المغرب';
  static const isha = 'العشاء';
  static const allPrayersDone = 'الخمسة كاملين اليوم';

  // NowCard
  static const nowWake = 'صباح الخير. إمتى صحيت؟';
  static const nowWakeCta = 'صحيت هلأ';
  static const nowWakeOther = 'بوقت تاني';
  static String nowPrayerDue(String prayer, String since) => '$prayer أذّن من $since';
  static String nowPrayerJustIn(String prayer) => 'هلأ وقت $prayer';
  static String nowPrayerCta(String prayer) => 'صلّيت $prayer';
  static String nowNext(String prayer, String inTime) => '$prayer بعد $inTime';
  static const nowGym = 'يوم جيم. رحت؟';
  static const nowGymCta = 'رحت';
  static const nowWindDown = 'قرّب وقت النوم';
  static String nowSleepTarget(String time) => 'هدفك تنام $time';
  static const nowSleep = 'رايح تنام؟';
  static const nowSleepCta = 'رايح أنام';
  static const nowAllDone = 'يوم مكتمل لهلأ';
  static const nowCalm = 'ما في شي مستعجل هلأ';

  /// "١٢ د", "ساعة و١٠ د", "٢ ساعات" — short durations for the NowCard.
  static String duration(Duration d) {
    final total = d.inMinutes < 1 ? 1 : d.inMinutes;
    final h = total ~/ 60;
    final m = total % 60;
    final min = '${arNum(m)} د';
    if (h == 0) return min;
    final hours = h == 1 ? 'ساعة' : (h == 2 ? 'ساعتين' : '${arNum(h)} ${ArNouns.hour.unit(h)}');
    return m == 0 ? hours : '$hours و$min';
  }

  // Habit tiles
  static const quran = 'القرآن';
  static const gym = 'الجيم';
  static const focus = 'التركيز';
  static const wakeGoal = 'الهدف ٩:٠٠';
  static const outreach = 'تواصل';
  static const outreachSheetTitle = 'التواصل · عروض ورسائل ومتابعات';
  static const outreachUnit = 'تواصل';
  static String outreachOfTarget(int target) => 'من ${arNum(target)}';
  static String outreachSemantics(int n, int target) =>
      'التواصل للشغل، ${arNum(n)} من ${arNum(target)}';
  static const hintAddOutreach = 'اضغط مرتين لتزيد تواصل';
  static const english = 'الإنجليزي';
  static const wake = 'صحيت';
  static const sleep = 'نمت';
  static const noTime = '—';
  static const gymDone = 'رحت ✓';
  static const gymToday = 'يوم جيم';
  static const gymRest = 'مش يومه';
  static const tapToLog = 'اضغط تسجّل هلأ';

  /// Late in the day "now" is the wrong answer: ask for the time.
  static const wakeAskTime = 'صحيت الساعة كم؟';
  static String pagesUnit(int n) => ArNouns.page.unit(n);
  static String pagesOfTarget(int target) => 'من ${arNum(target)} ${ArNouns.page.unit(target)}';
  static String sessionsUnit(int n) => ArNouns.session.unit(n);
  static const minutesShort = 'د';

  static String quranSemantics(int n, int target) =>
      'القرآن، ${ArNouns.page.count(n)} من ${arNum(target)}';
  static String focusSemantics(int n) => 'التركيز، ${ArNouns.session.count(n)}';
  static String englishSemantics(int n) => 'الإنجليزي، ${ArNouns.minute.count(n)}';
  static const hintAddPage = 'اضغط مرتين لتزيد صفحة';
  static const hintAddSession = 'اضغط مرتين لتزيد جلسة';
  static String hintAddMinutes(int n) => 'اضغط مرتين لتزيد ${ArNouns.minute.count(n)}';
  static const actionDecrease = 'نقّص';
  static const actionEdit = 'عدّل الرقم';
  static String gymSemantics({required bool done, required bool gymDay}) =>
      'الجيم، ${gymDay ? 'اليوم يوم جيم' : 'مش يوم جيم'}، ${done ? 'مسجّل' : 'مش مسجّل'}';
  static String timeSemantics(String label, String? time) =>
      time == null ? '$label، مش مسجّل' : '$label الساعة $time';

  // Counter sheet
  static const quranSheetTitle = 'القرآن · صفحات';
  static const focusSheetTitle = 'التركيز · جلسات';
  static const englishSheetTitle = 'الإنجليزي · دقايق';
  static const done = 'تمام';
  static String plus(int n) => '+${arNum(n)}';

  // Time sheet
  static const wakeSheetTitle = 'وقت الصحيان';
  static const sleepSheetTitle = 'وقت النوم';
  static const timeNowWake = 'صحيت هلأ';
  static const timeNowSleep = 'رايح هلأ';
  static const time15 = 'قبل ١٥ د';
  static const time60 = 'قبل ساعة';
  static const timePick = 'اختار وقت';
  static const timeClear = 'امسح';
  static const sleepLogicalDay = 'قبل ٥ الصبح بينحسب على ليلة أمس';

  // Prayer sheet
  static String prayerSheetTitle(String prayer, String time) => '$prayer · $time';
  static const prayerOnTime = 'صلّيتها بوقتها';
  static const prayerLate = 'صلّيتها متأخر';
  static const prayerNotLogged = 'مش مسجّلة';
  static const prayerLateNote = 'متأخر = بعد ما أذّن اللي بعدها';

  // Toasts (undo snackbars)
  static String loggedPrayer(String prayer) => 'انسجلت $prayer ✓';
  static String alreadyLogged(String prayer) => '$prayer مسجّلة من قبل';
  static String loggedPrayerOnTime(String prayer) => 'انسجلت $prayer بوقتها ✓';
  static const markLate = 'كانت متأخرة؟';
  static const saveAndAddMore = 'احفظ وضيف كمان';
  static String markedLate(String prayer) => '$prayer: متأخرة';
  static String quranNow(int n) => 'القرآن اليوم: ${ArNouns.page.count(n)}';
  static String focusNow(int n) => 'التركيز اليوم: ${ArNouns.session.count(n)}';
  static String englishNow(int n) => 'الإنجليزي اليوم: ${ArNouns.minute.count(n)}';
  static const gymLogged = 'الجيم انسجل ✓';
  static const gymAlready = 'الجيم مسجّل من قبل';
  static String wokeAt(String time) => 'صحيت $time';
  static const goodnight = 'تصبح على خير 🌙';
  static const sleepSavedOnYesterday = 'انحفظ النوم على ليلة أمس (قبل ٥ الصبح)';

  // Expenses
  static const expenseTitle = 'مصروف';
  static const expensesToday = 'مصاريف اليوم';
  static const noExpenses = 'ما صرفت شي لهلأ';
  static String expensesCount(int n) => ArNouns.expense.count(n);
  static const addExpense = 'ضيف مصروف';
  static const invalidAmount = 'اكتب المبلغ أول';
  static const addMore = 'انحفظ، ضيف كمان';
  static const noteHint = 'ملاحظة (اختياري)';
  static const addNote = 'ملاحظة';
  static const switchCurrency = 'بدّل العملة';
  static String expenseSaved(String amount, String category) => '$amount · $category';
  static const expenseDeleted = 'انحذف المصروف';
  static const deleteExpense = 'احذف';
  static const pickCategoryHint = 'اضغط على النوع وبينحفظ';

  static const categoryFood = 'أكل';
  static const categoryCoffee = 'قهوة';
  static const categoryTransport = 'مواصلات';
  static const categorySubs = 'اشتراكات';
  static const categoryWife = 'الزوجة';
  static const categoryClothes = 'لبس';
  static const categoryOuting = 'طلعة';
  static const categoryTools = 'أدوات';
  static const categoryOther = 'غيره';

  static const currencyEgp = 'ج.م';
  static const currencyUsd = r'$';
  static const currencyEgpName = 'جنيه';
  static const currencyUsdName = 'دولار';

  /// `50 ج.م` / `$12.5` — trailing `.0` dropped so the list stays calm.
  static String money(double amount, {required bool usd}) {
    final v = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
    return usd ? '\$${arNum(v)}' : '${arNum(v)} ج.م';
  }

  // Quran tap = usual session size (UX audit wave B)
  static String quranAdded(int step, int total) =>
      '+${arNum(step)} ${ArNouns.page.unit(step)} · صاروا ${arNum(total)}';
  static const quranJustOne = '+١ بس';
  static String hintAddPages(int n) => 'اضغط مرتين لتزيد ${ArNouns.page.count(n)}';
  static String progressOf(int done, int target) => '${arNum(done)} من ${arNum(target)}';
  static String focusOfTarget(int target) => 'من ${arNum(target)} ${ArNouns.session.unit(target)}';

  // Ramadan tile (replaces the Ramadan card on Today)
  static String iftarAt(String time) => 'الفطار $time';

  // Expenses row
  static const showExpenses = 'ورجيني المصاريف';
  static const hideExpenses = 'خبّي المصاريف';
  static const noExpensesShort = 'لسا ولا شي';

  // Evening ritual: the day's note
  static const ritualNoteHint = 'كلمة عن اليوم (اختياري)';

  // Day mode (normal / light / travel / sick / off)
  static const dayModeTitle = 'شو نوع اليوم؟';
  static const dayModeNormal = 'يوم عادي';
  static const dayModeLight = 'اليوم الأدنى';
  static const dayModeTravel = 'سفر';
  static const dayModeSick = 'تعبان';
  static const dayModeOff = 'إجازة';
  static const dayModeNormalHint = 'الأهداف زي ما هي';
  static const dayModeLightHint = 'يوم صعب؟ الصلوات + صفحة + سجّل نومك، وهيك يومك كامل';
  static const dayModeTravelHint = 'سجّل اللي بتقدر عليه، والباقي مش مشكلة';
  static const dayModeSickHint = 'سلامتك. الأهداف نصها، والسلاسل ما بتنكسر';
  static const dayModeOffHint = 'السلاسل ما بتنكسر، وما في تذكير الليلة';
  static String dayModeSemantics(String mode) => 'نوع اليوم: $mode';
  static const dayModeHintTap = 'اضغط مرتين لتغيّره';

  // Settings → tiles on Today
  static const tilesSection = 'مربعات اليوم';
  static const tileAuto = 'تلقائي';
  static const tileAlways = 'دايمًا';
  static const tileHidden = 'مخفي';
  static const wakeSleepTile = 'الصحيان والنوم';
  static const tileVisibilityHint =
      'تلقائي: حسب المرحلة ووقت اليوم. المخفي بتقدر تسجّله من زر (+).';
}
