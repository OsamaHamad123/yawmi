import 'digits.dart';

/// Arabic count phrases ("صفحة وحدة", "صفحتين", "٣ صفحات", "١١ صفحة").
///
/// Arabic has four count forms that matter here (CLDR one/two/few/many):
/// 1 → [one] (a full phrase), 2 → [two] (dual, a full phrase),
/// n % 100 in 3..10 → "n [few]" (plural noun), anything else (0, 11–99,
/// 100, …) → "n [many]" (singular noun). Scoped in a class (not a top-level
/// function) so it can't clash with another feature's helper in the
/// `strings_ar.dart` barrel.
class ArCount {
  const ArCount({required this.one, required this.two, required this.few, required this.many});

  final String one;
  final String two;
  final String few;
  final String many;

  String call(int n) {
    if (n == 1) return one;
    if (n == 2) return two;
    final mod = n % 100;
    if (mod >= 3 && mod <= 10) return '${arNum(n)} $few';
    return '${arNum(n)} $many';
  }

  /// Just the noun that fits after "x من [n]" ("٣ من ٧ صفحات").
  String noun(int n) {
    final mod = n % 100;
    return mod >= 3 && mod <= 10 ? few : many;
  }

  static const pages = ArCount(one: 'صفحة وحدة', two: 'صفحتين', few: 'صفحات', many: 'صفحة');
  static const days = ArCount(one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يوم');
  static const times = ArCount(one: 'مرة وحدة', two: 'مرتين', few: 'مرات', many: 'مرة');
  static const sessions = ArCount(one: 'حصة وحدة', two: 'حصتين', few: 'حصص', many: 'حصة');
  static const nights = ArCount(one: 'ليلة وحدة', two: 'ليلتين', few: 'ليالي', many: 'ليلة');
  static const items = ArCount(one: 'بند واحد', two: 'بندين', few: 'بنود', many: 'بند');
  static const areas = ArCount(one: 'مجال واحد', two: 'مجالين', few: 'مجالات', many: 'مجال');
  static const prayers = ArCount(one: 'صلاة وحدة', two: 'صلاتين', few: 'صلوات', many: 'صلاة');
  static const tasks = ArCount(one: 'مهمة وحدة', two: 'مهمتين', few: 'مهام', many: 'مهمة');
}

/// Arabic strings for the week feature (Week tab + weekly check-in).
abstract final class WeekStrings {
  static const title = 'الأسبوع';

  static String weekN(int week) => 'الأسبوع ${arNum(week)}';
  static String previewWeek(int week) => 'معاينة الأسبوع ${arNum(week)}';
  static String phaseN(int phase) => 'المرحلة ${arNum(phase)}';
  static String monthN(int month) => 'الشهر ${arNum(month)}';

  /// Under the month headline: these items are the month's, not the week's.
  static const monthlyNote = 'البنود صارت شهرية: عندك الشهر كله لتخلّصها';

  /// "٣ من ٩" — Arabic reads naturally with "من", not a slash + "تم".
  static String doneOf(int done, int total) => '${arNum(done)} من ${arNum(total)}';
  static String doneOfLabel(int done, int total) => 'خلّصت ${doneOf(done, total)}';

  static const _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', //
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  static const _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static String weekday(DateTime d) => _weekdays[d.weekday - 1];

  /// "٦–١٢ ديسمبر" or "٢٧ ديسمبر – ٢ يناير".
  static String range(DateTime from, DateTime to) => from.month == to.month
      ? '${arNum(from.day)}–${arNum(to.day)} ${_months[from.month - 1]}'
      : '${arNum(from.day)} ${_months[from.month - 1]} – ${arNum(to.day)} ${_months[to.month - 1]}';

  /// Calm pre-start chip: "بيبلّش الأحد ٦ ديسمبر".
  static String startsOn(DateTime d) =>
      'بيبلّش ${weekday(d)} ${arNum(d.day)} ${_months[d.month - 1]}';
  static const previewNote = 'هاد شكل أسبوعك الأول. جهّز حالك، ولسا ما في شي مطلوب.';

  // Review card
  static const reviewTitle = 'مراجعة Claude للأسبوع';
  static const myReviewTitle = 'مراجعتك للأسبوع';
  static const askClaude = 'خلّي Claude يراجع أسبوعك';
  static const askClaudeHint = 'بيقرا أرقام الأسبوع ومراجعتك، وبيقترح مهام لبكرة';
  static const askClaudeWorking = 'عم نبعت الطلب…';
  static const askClaudeRequested = 'طلبتها ✓';
  static const askClaudeRequestedHint = 'Claude بيكتب مراجعتك خلال ساعتين تقريبًا، وبتطلع هون';
  static const askClaudeFailed = 'ما زبطت هلأ. تأكد من النت وجرّب كمان شوي';
  static const reviewSummary = 'الملخص';
  static const reviewWins = 'شو زبط';
  static const reviewNextFocus = 'التركيز الجاي';

  // Items
  static const noItems = 'ما في بنود لهالأسبوع. اسحب لتحدّث';
  static const allDone = 'خلّصت بنود أسبوعك. وقت المراجعة يوم الجمعة';
  static const thisWeekProgress = 'تقدّمك هالأسبوع';
  static String laterAreas(int n) => '${ArCount.areas(n)} بتبلّش لاحقاً';

  // One home per destination: the plan and every review live on Week.
  static const planRowHint = 'الرحلة، وكل مجال لحاله';
  static const reviewsSection = 'المراجعات';
  static const checkinEarlyHint = 'وقتها من الخميس المسا للسبت، بس فيك تبلّش هلأ';
  static const openRoadmap = 'الخطة';

  // Metric lines on items ("٢٨ من ٣٥ صلاة").
  static String metricPrayers(int v, int target) =>
      '${doneOf(v, target)} ${ArCount.prayers.noun(target)}';
  static String metricPages(int v, int target) =>
      '${doneOf(v, target)} ${ArCount.pages.noun(target)}';
  static String metricGym(int v, int target) =>
      '${doneOf(v, target)} ${ArCount.sessions.noun(target)}';
  static String metricSleep(int v, int target) =>
      '${doneOf(v, target)} ${ArCount.nights.noun(target)} بالموعد';
  static const metricFromLogs = 'محسوب من تسجيلك اليومي';

  // Free tasks
  static const tasksTitle = 'مهام إضافية';
  static const noTasks = 'ما في مهام إضافية. ضيف وحدة إذا في شي ببالك';
  static const addTask = 'ضيف مهمة';
  static const add = 'ضيف';
  static const taskHint = 'شو المهمة؟';
  static const areaOptional = 'المجال (اختياري)';
  static const noArea = 'بدون مجال';
  static const fromClaude = 'من المراجعة';
  static const fromClaudeA11y = 'مضافة من المراجعة';
  static const taskDeleted = 'انحذفت المهمة';
  static const taskAdded = 'انضافت المهمة لهالأسبوع';
  static const markDone = 'علّمها خلصت';
  static const markOpen = 'رجّعها مفتوحة';

  // Check-in entry card
  static const checkinCardTitle = 'وقت المراجعة';
  static const checkinCardBody = '٥ دقايق: أرقام أسبوعك، شو زبط، وشو بدك تركّز عليه الجاي.';
  static const checkinStart = 'ابدأ المراجعة';
  static const checkinDone = 'عملت مراجعتك لهالأسبوع';

  // Check-in flow
  static String stepOf(int step, int total) => 'خطوة ${arNum(step)} من ${arNum(total)}';
  static const next = 'التالي';
  static const back = 'رجوع';
  static const close = 'سكّر';
  static const finish = 'خلّصت المراجعة';

  static const step1Title = 'أسبوعك بالأرقام';
  static const step1Note = 'محسوبة لحالها من تسجيلك. بدون جلد ذات.';
  static const step2Title = 'شو أكتر شي زبط معك؟';
  static const step3Title = 'شو اللي عطّلك؟';
  static const step4Title = 'على شو بدك تركّز الأسبوع الجاي؟';
  static const step4Note = 'اختار من ١ لـ ٣. أقل = أوضح.';
  static const winsHint = 'سطر أو اثنين…';
  static const obstaclesHint = 'مثلاً: نمت متأخر الخميس…';
  static const suggestions = 'اقتراحات';
  static const noFocusOptions = 'ما في بنود للأسبوع الجاي بالخطة. خلّص المراجعة عادي.';
  static const claudeReviewTitle = 'مراجعة Claude';
  static const claudeAlreadyWrote =
      'Claude كتب مراجعة هالأسبوع، فخلّيناها متل ما هي. بتلاقيها بصفحة الأسبوع.';

  static const rowPrayers = 'الصلاة';
  static const rowQuran = 'القرآن';
  static const rowGym = 'الجيم';
  static const rowSleep = 'النوم';
  static const rowItems = 'البنود';

  static String prayersOnTime(int v, int possible) => '${doneOf(v, possible)} بوقتها';
  static String quranLine(int pages, int days) =>
      pages == 0 ? 'ولا صفحة لسا' : '${ArCount.pages(pages)} · ${ArCount.days(days)}';
  static String gymLine(int n) => n == 0 ? 'ولا حصة لسا' : ArCount.sessions(n);
  static String sleepAvg(String time) => 'متوسط النوم $time';
  static const sleepNone = 'ما سجّلت نوم';
  static String itemsLine(int done, int total) => '${doneOf(done, total)} خلصوا';

  /// "ما يفوت مرتين": the gentle rule instead of a streak that resets.
  static const neverMissedTwiceQuran = 'ما فوّتّ القرآن يومين ورا بعض';
  static const neverMissedTwicePrayers = 'ما فوّتّ صلاة يومين ورا بعض';
  static String fajrDays(int n, int of) => 'الفجر ${doneOf(n, of)}';
  static String itemsDoneWin(int n) => 'خلّصت ${ArCount.items(n)}';

  static const obstacleChips = ['النوم', 'الشغل', 'الموبايل', 'التعب', 'مناسبات', 'المزاج'];

  static const savedTitle = 'تمام، انحفظت مراجعتك';
  static String nextWeekReady(int week) => '${weekN(week)} جاهز';
  static const saveError = 'ما انحفظت، جرّب كمان مرة';

  // What the check-in writes to `weekly_reviews` (read by Claude too).
  static const gotInTheWay = 'اللي عطّلني';

  // Plan v3's three Friday numbers.
  static const numbersTitle = 'أرقام الأسبوع';
  static const numbersReceived = 'مقبوض';
  static const numbersOutreach = 'تواصل';
  static const numbersWoke = 'صحيت ع ٩';
  static String numbersOutOf(int n, int of) => '${arNum(n)}/${arNum(of)}';
}
