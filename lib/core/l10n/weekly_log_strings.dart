import 'digits.dart';

/// Area counters (K1), wins (K5) and the monthly body check-in (G3):
/// the check-in steps, the archive screens and the Stats card.
abstract final class WeeklyLogStrings {
  // Check-in: shared
  static const skip = 'تخطّي';

  // Check-in: wins (3 lines)
  static const winsNote = 'لحد ٣ انتصارات. حتى الصغيرة بتنحسب.';
  static String winHint(int n) => 'انتصار ${arNum(n)}';
  static String winLabel(int n) => 'الانتصار ${arNum(n)}';

  // Check-in: area counters
  static const countersTitle = 'أرقام مجالاتك';
  static const countersNote = 'كل رقم اختياري. فاضي يعني ما بتعرف، مش صفر.';
  static const whatWorked = 'إيه اللي نفع؟';
  static const whatWorkedHint = 'سطر واحد…';

  // Counter labels (keys live in area_counter_config.dart)
  static const offers = 'عروض اتبعتت';
  static const replies = 'ردود';
  static const calls = 'مكالمات';
  static const deals = 'عقود جديدة';
  static const collectedUsd = r'فلوس اتحصّلت ($)';
  static const videos = 'فيديوهات اتنشرت';
  static const leads = 'رسايل عملاء';
  static const savesShares = 'حفظ ومشاركة';
  static const routineDays = 'أيام الروتين (من ٧)';
  static const conversations = 'محادثات';
  static const confidence = 'الثقة (١–١٠)';
  static const techHours = 'ساعات تقنية';
  static const katas = 'كاتات';
  static const showcasePrs = 'PRs بمشروع العرض';
  static const requests = 'طلبات تواصل';
  static const accepted = 'اتقبلت';
  static const comments = 'تعليقات مفيدة';
  static const readingDays = 'أيام القراءة (من ٧)';
  static const courageSteps = 'درجات مواجهة';
  static const phoneHours = 'ساعات الموبايل/يوم';
  static const outcomesHit = 'نتائج اتحققت (من ٣)';

  // Check-in: body (monthly)
  static const bodyTitle = 'فحص الجسم الشهري';
  static const bodyNote = 'مرة بالشهر، أول جمعة. كله اختياري.';
  static const weight = 'الوزن (كجم)';
  static const waist = 'الوسط (سم)';
  static const energy = 'الطاقة هالشهر (١–١٠)';

  // Week: entry rows
  static const winsArchive = 'أرشيف الانتصارات';
  static const countersHistory = 'أرقام المجالات';
  static String winsCount(int n) => '${arNum(n)} انتصار لحد هلأ';

  // Archives
  static const noWins = 'لسا ما في انتصارات. بتنضاف من مراجعة الجمعة.';
  static const noCounters = 'لسا ما في أرقام. بتنضاف من مراجعة الجمعة.';
  static String weekN(int week) => 'الأسبوع ${arNum(week)}';

  // Stats: body trend
  static const bodyCardTitle = 'الجسم · شهري';
  static const weightRow = 'الوزن';
  static const waistRow = 'الوسط';
  static const energyRow = 'الطاقة';
  static String kg(num v) => '${arNum(v)} كجم';
  static String cm(num v) => '${arNum(v)} سم';
  static String outOf10(num v) => '${arNum(v)} من ١٠';
  static const firstReading = 'أول قراءة';
  static const same = 'زي الشهر اللي فات';
  static String up(String v) => '▲ $v عن الشهر اللي فات';
  static String down(String v) => '▼ $v عن الشهر اللي فات';
  static String series(String values) => 'آخر الشهور: $values';
}
