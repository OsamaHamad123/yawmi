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

  // Income goal (Week screen): the plan's north star.
  static const incomeGoalCardTitle = 'دخل هالشهر';
  static const incomeGoalTitle = 'هدف الدخل الشهري';
  static const incomeGoalSet = 'حط هدف دخل شهري';
  static const incomeGoalWhy = 'الدخل أولويتك الأولى: خلّيه قدّام عينك كل أسبوع';
  static const incomeGoalHint = 'مثلاً ٣٠٠٠';
  static const incomeGoalNoRate = 'في دخل بالجنيه مش محسوب: حط سعر الدولار من الفلوس';
  static String incomeGoalOf(int earned, int goal) => '\$${arNum(earned)} من \$${arNum(goal)}';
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

  // J6: work expenses
  static const expenseSheetTitle = 'المصروف';
  static const workExpense = 'مصروف شغل';
  static const workExpenseHint = 'ما بينحسب من صرفك الشخصي ولا من الحدود';
  static const workTag = 'شغل';
  static String workThisMonth(String v) => 'مصاريف شغل $v (برّا الحساب الشخصي)';
  static const markedWork = 'صار مصروف شغل';
  static const markedPersonal = 'رجع مصروف شخصي';

  // G4: eating out
  static String eatingOut(int days) =>
      days == 0 ? 'ما أكلت برّا هالشهر' : 'أكلت برّا ${dayCount(days)} هالشهر';

  // J4: income allocation (envelopes)
  static const envelopesTitle = 'تقسيم الدخل';
  static const envSavings = 'ادخار وطوارئ';
  static const envDebt = 'ديون';
  static const envWork = 'ظرف الشغل';
  static const envVault = 'خزنة الدخل';
  static const envelopesEmpty = 'لما تسجّل دخل وتقسّمه، بيبيّن هون كم راح لكل ظرف.';
  static String unsplitIncome(int n) => 'في ${entries(n)} دخل ما انقسمت. اضغط عليها تحت لتقسّمها.';
  static const allocationSheetTitle = 'قسّم الدخل';
  static const allocationHint = 'تقسيم على الورق بس، ما في فلوس بتتحرك. حوّلهم بإيدك نفس اليوم.';
  static const allocationConfirm = 'سجّل التقسيم';
  static const allocationSkip = 'مش هلأ';
  static const allocationClear = 'شيل التقسيم';
  static String incomeAndSplitSaved(String v) => 'انسجل دخل $v مع التقسيم';
  static const allocationSaved = 'انسجل التقسيم';
  static const allocationCleared = 'انشال التقسيم';
  static const allocationSettings = 'النسب';
  static const allocationSettingsTitle = 'نسب التقسيم';
  static const allocationSettingsHint = 'من كل دخل، قبل أي صرف. الباقي بيضل بخزنة الدخل.';
  static String percentRest(int n) => 'لخزنة الدخل: ${arNum(n)}٪';
  static const percentTooMuch = 'المجموع أكتر من ١٠٠٪';
  static const percentsSaved = 'انحفظت النسب';
  static String percent(int n) => '${arNum(n)}٪';

  // J5: receivables
  static const receivablesTitle = 'فلوس إلك عند الناس';
  static const add = 'ضيف';
  static const noReceivables = 'ما في فلوس مستنيها.';
  static String receivablesTotal(String v) => 'المجموع $v';
  static const receivableSheetTitle = 'فلوس مستحقة';
  static const fromWhom = 'من مين؟';
  static const needWho = 'اكتب من مين';
  static const expectedOn = 'متى المفروض توصل';
  static const lastFollowUp = 'آخر متابعة';
  static const noDate = 'بلا تاريخ';
  static const followedUpToday = 'تابعت اليوم';
  static const markPaid = 'وصلت';
  static const receivableSaved = 'انحفظت';
  static const receivableDeleted = 'انحذفت';
  static String receivablePaid(String who) => 'وصلت فلوس $who';
  static String expectedLabel(String d) => 'متوقعة $d';
  static String overdueLabel(int days) => 'متأخرة ${dayCount(days)}';
  static String followUpLabel(String d) => 'آخر متابعة $d';
  static const reminderChannel = 'تذكير الفلوس';
  static const reminderChannelDesc = 'مواعيد الفلوس اللي إلك عند الناس';
  static String reminderDueTitle(String who) => 'اليوم موعد فلوس $who';
  static String reminderFollowTitle(String who) => 'تابع مع $who';
  static String reminderBody(String v) => '$v لسا ما وصلت؟ ابعتله رسالة قصيرة.';

  // J7: subscriptions / fixed monthly expenses
  static const subsTitle = 'مصاريف ثابتة شهرية';
  static const noSubs = 'ضيف اشتراكاتك الشهرية، وبنسألك عنها بيومها.';
  static const dueTitle = 'اشتراك مستحق';
  static const confirmDue = 'سجّله';
  static const skipDue = 'مش هالشهر';
  static String subLogged(String name) => 'انسجل $name';
  static const subSkipped = 'تمام، مش هالشهر';
  static const subSheetTitle = 'مصروف ثابت شهري';
  static const name = 'الاسم';
  static const needName = 'اكتب الاسم';
  static const dayOfMonth = 'يوم الدفع بالشهر';
  static String everyMonthOn(int day) => 'كل شهر يوم ${arNum(day)}';
  static const subSaved = 'انحفظ';
  static const subDeleted = 'انحذف';
  static const category = 'النوع';

  // Expense sheet: "usual" one-tap buttons + category settings (device-only)
  static const usualTitle = 'المعتاد هالوقت';
  static String saveUsual(String amount, String category) => 'احفظ $category $amount';
  static const categoriesSettings = 'أنواع المصاريف';
  static String categoriesSummary(int hidden) =>
      hidden == 0 ? 'كلها ظاهرة' : '${arNum(hidden)} مخفية';
  static const categoriesHint = 'الاسم والإخفاء على هالجهاز بس';
  static const renameCategory = 'غيّر الاسم';
  static const renameHint = 'فاضي = الاسم الأصلي';
  static const showInSheet = 'ظاهر';
  static const otherAlwaysShown = 'دايماً ظاهر';
  static const saveName = 'احفظ';

  // Export (share sheet)
  static const exportSubject = 'بيانات دأب';
  static const exportText = 'نسخة من أيامك ومصاريفك ودخلك (CSV)';
}
