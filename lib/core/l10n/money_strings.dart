import 'digits.dart';

/// Arabic plural for a counted noun: ١ يوم · يومين · ٣ أيام · ١١ يوم.
/// Private on purpose (a shared `plural.dart` may land from another
/// workstream; this avoids a name clash until then).
String _plural(int n, String one, String two, String few) {
  if (n == 2) return two;
  final r = n % 100;
  final word = (r >= 3 && r <= 10) ? few : one;
  return '${arNum(n)} $word';
}

/// Arabic strings for the money feature (and the CSV export share sheet,
/// which has no strings file of its own).
abstract final class MoneyStrings {
  static const title = 'الفلوس';

  // Month hero
  static const spentThisMonth = 'صرفت هالشهر';
  static String incomeThisMonth(String v) => 'دخل هالشهر $v';
  static const noIncomeYet = 'ما في دخل مسجّل هالشهر';
  static String approxEgp(String v) => '≈ $v';
  static String spendOfIncome(int pct) => 'الصرف من الدخل ${arNum(pct)}٪';
  static const noRate = 'ما في سعر صرف للدولار';
  static const setRate = 'حطّه هلأ';
  static const rateTitle = 'سعر الدولار بالجنيه';
  static const rateSaved = 'انحفظ السعر';
  static const emptyMonth = 'أول مصروف بيبلّش القصة. سجّله من زر (+) تحت.';

  // كم بيكفّي
  static const runwayTitle = 'كم بيكفّي؟';
  static const runwayFromLimits = 'من مجموع حدودك الشهرية';
  static const runwayFromIncome = 'من دخل هالشهر';
  static const runwayExhausted = 'خلص المبلغ هالشهر. خفّف لآخر الشهر.';
  static const runwayNoSpend = 'لسا ما صرفت شي هالشهر';
  static const runwayLasts = 'بهالمعدّل بيكفّي لآخر الشهر';
  static String runwayDays(int days) =>
      'بهالمعدّل بيكفّي ${days == 0 ? 'أقل من يوم' : dayCount(days)} بس';
  static String runwayToMonthEnd(int days) =>
      days == 0 ? 'آخر يوم بالشهر' : 'باقي للشهر ${dayCount(days)}';
  static String runwayRemaining(String v) => 'باقي $v';
  static String runwayPace(String v) => 'معدّلك $v باليوم';
  static String runwaySafe(String v) => 'لتوصل لآخر الشهر: $v باليوم';
  static const runwayNeedsBase = 'حط حدود شهرية أو سجّل دخلك لنقلّك كم بيكفّي';

  // Categories + limits
  static const whereItWent = 'وين راحت';
  static const editLimits = 'الحدود';
  static const noExpenses = 'ما صرفت شي هالشهر';
  static String ofLimit(String spent, String limit) => '$spent من $limit';
  static String budgetWarn(String cat, int pct) => '$cat وصلت ${arNum(pct)}٪ من حدّها';
  static String budgetOver(String cat) => '$cat تعدّت حدّها';
  static const catFood = 'أكل';
  static const catCoffee = 'قهوة';
  static const catTransport = 'مواصلات';
  static const catSubs = 'اشتراكات';
  static const catWife = 'المدام';
  static const catClothes = 'لبس';
  static const catOuting = 'طلعات';
  static const catTools = 'أدوات';
  static const catOther = 'غيره';

  // Limits sheet
  static const limitsTitle = 'الحدود الشهرية';
  static const limitsHint = 'بالجنيه. اتركه فاضي إذا ما بدك حد لهالنوع.';
  static const limitsSuggest = 'اقترح لي من الشهر الماضي';
  static const limitsNoSuggestion = 'ما في صرف بالشهر الماضي لنقترح منه';
  static const limitsSaved = 'انحفظت الحدود';
  static const noLimit = 'بلا حد';
  static const localOnlyNote = 'الحدود محفوظة على هالجهاز بس.';

  // Transactions
  static const recentExpenses = 'المصاريف';
  static const showAll = 'كلها';
  static const showLess = 'أقل';
  static const expenseDeleted = 'انحذف المصروف';

  // Income
  static const income = 'الدخل';
  static const addIncome = 'ضيف دخل';
  static const incomeSheetTitle = 'دخل';
  static const noIncome = 'ما في دخل مسجّل هالشهر';
  static const amount = 'المبلغ';
  static const note = 'ملاحظة (اختياري)';
  static const date = 'التاريخ';
  static const today = 'اليوم';
  static const pickSource = 'اختار المصدر بيحفظ';
  static const needAmount = 'اكتب المبلغ أول';
  static const invalidAmount = 'اكتب مبلغ صحيح';
  static const incomeDeleted = 'انحذف الدخل';
  static String incomeSaved(String v) => 'انسجل دخل $v';
  static const srcFriend = 'صاحبي';
  static const srcOwnClient = 'عميل خاص';
  static const srcRetainer = 'عقد شهري';
  static const srcHourly = 'بالساعة';
  static const srcOther = 'غيره';
  static const save = 'احفظ';

  // Counted nouns.
  static String dayCount(int n) => _plural(n, 'يوم', 'يومين', 'أيام');
  static String entries(int n) => _plural(n, 'معاملة', 'معاملتين', 'معاملات');

  // Export (share sheet)
  static const exportSubject = 'بيانات دأب';
  static const exportText = 'نسخة من أيامك ومصاريفك ودخلك (CSV)';
}
