/// All user-facing Arabic strings live under `lib/core/l10n/`.
///
/// Shared strings are here; each feature owns its own file
/// (`today_strings.dart`, `week_strings.dart`, …) so parallel work never
/// collides on one giant file. Import this barrel to get everything.
library;

import 'digits.dart';

export 'ai_strings.dart';
export 'catch_up_strings.dart';
export 'digits.dart';
export 'focus_strings.dart';
export 'habits_strings.dart';
export 'home_widget_strings.dart';
export 'insights_strings.dart';
export 'money_strings.dart';
export 'monthly_review_strings.dart';
export 'notifications_strings.dart';
export 'onboarding_strings.dart';
export 'prayer_strings.dart';
export 'quick_entry_strings.dart';
export 'quran_strings.dart';
export 'ramadan_strings.dart';
export 'ritual_strings.dart';
export 'roadmap_strings.dart';
export 'settings_strings.dart';
export 'stats_strings.dart';
export 'today_strings.dart';
export 'wake_detect_strings.dart';
export 'week_plan_strings.dart';
export 'week_strings.dart';
export 'weekly_log_strings.dart';
export 'work_strings.dart';

abstract final class S {
  static const appName = 'دأب';

  // Navigation
  static const navToday = 'اليوم';
  static const navWeek = 'الأسبوع';
  static const navMoney = 'الفلوس';
  static const navProgress = 'التقدّم';
  static const navRoadmap = 'الخطة';
  static const navStats = 'الإحصائيات';
  static const settings = 'الإعدادات';

  // Quick-log (+) button and sheet
  static const quickLogLabel = 'سجّل';
  static const quickLogSemantics = 'سجّل بسرعة';
  static const quickLogTitle = 'سجّل';
  static const qlExpense = 'مصروف';
  static const qlPrayer = 'صلّيت';
  static const qlQuran = '+١ صفحة';
  static const qlGym = 'جيم';
  static const qlFocus = 'تركيز';
  static const qlEnglish = 'إنجليزي';
  static const qlIncome = 'دخل';
  static const qlTask = 'مهمة';
  static const qlSleep = 'رايح أنام';

  // Progress tab (interim: hosts Stats + a link to the Roadmap)
  static const progressRoadmapTitle = 'الخطة: المجالات العشرة';
  static const progressRoadmapSubtitle = 'كل مجال وين واصل فيه';

  // Sync indicator
  static const syncPending = 'في تغييرات لسا ما تزامنت';
  static const syncOffline = 'ما في نت، محفوظ على الجهاز';
  static const syncProblem = 'في شي ما تزامن';
  static const synced = 'كله متزامن';

  // Common
  static const save = 'حفظ';
  static const cancel = 'إلغاء';
  static const delete = 'حذف';
  static const undo = 'تراجع';
  static const retry = 'جرّب كمان مرة';
  static const loading = 'لحظة…';
  static const genericError = 'صار في مشكلة، جرّب كمان مرة';
  static const offlineSaved = 'انحفظ على الجهاز، رح يتزامن لما يرجع النت';
  static const empty = 'ما في شي لهلأ';
  static const egp = 'ج.م';
  static const usd = r'$';

  // Auth
  static const signInTitle = 'أهلاً فيك بدأب';
  static const signInSubtitle = 'سجّل دخول مرة وحدة وخلص';
  static const email = 'الإيميل';
  static const password = 'كلمة السر';
  static const signIn = 'دخول';
  static const checkEmail = 'بعتنالك إيميل تأكيد، أكّده وبعدين ادخل';
  static const invalidEmail = 'اكتب إيميل صحيح';
  static const shortPassword = 'كلمة السر لازم ٦ أحرف على الأقل';
  static const missingEnv =
      'إعدادات Supabase ناقصة. شغّل التطبيق مع --dart-define-from-file=env/dev.json';
  static const signOut = 'تسجيل خروج';
  static const noConnection = 'ما في نت، تأكد من الاتصال وجرّب كمان مرة';
  static const wrongCredentials = 'الإيميل أو كلمة السر غلط';
  static const alreadyRegistered = 'هالإيميل عنده حساب، ادخل بدل ما تعمل جديد';
  static const tooManyTries = 'محاولات كتير، استنى شوي وجرّب';
  static const signupDisabled = 'الحسابات الجديدة مقفولة، ادخل بحسابك الموجود';

  // Areas phase
  static String phase(int n) => 'المرحلة ${arNum(n)}';
  static String week(int n) => 'الأسبوع ${arNum(n)}';
  static String startsInPhase(int n) => 'بتبدأ بالمرحلة ${arNum(n)}';
  static const beforeStart = 'البرنامج لسا ما بلّش';
}
