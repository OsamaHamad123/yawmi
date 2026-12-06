import 'digits.dart';

/// Arabic plural for a counted noun: ١ تسجيل · تسجيلين · ٣ تسجيلات.
/// Private on purpose (a shared `plural.dart` may land from another
/// workstream; this avoids a name clash until then).
String _plural(int n, String one, String two, String few) {
  if (n == 2) return two;
  final r = n % 100;
  final word = (r >= 3 && r <= 10) ? few : one;
  return '${arNum(n)} $word';
}

/// Arabic strings for the settings feature.
abstract final class SettingsStrings {
  static const title = 'الإعدادات';

  // الحساب
  static const accountSection = 'الحساب';
  static const account = 'حسابك';
  static const synced = 'كل شي متزامن';
  static String pendingWrites(int n) => '${writes(n)} لسا ما وصلوا للسيرفر';
  static String failedWrites(int n) => '${writes(n)} رفضها السيرفر';

  // البرنامج
  static const programSection = 'البرنامج';
  static const programStart = 'بداية البرنامج';

  // الصلاة
  static const prayerSection = 'الصلاة';
  static const city = 'المدينة';
  static const method = 'طريقة الحساب';
  static const methodName = 'الهيئة المصرية';

  // التنبيهات
  static const notificationsSection = 'التنبيهات';
  static const prayerAlerts = 'الصلوات';
  static String prayersOn(int n) => '${arNum(n)} من ٥';
  static const morning = 'خطة اليوم';
  static const logReminder = 'تذكير التسجيل';
  static const windDown = 'وقت تطفي الشاشات';
  static const windDownTime = 'الوقت';
  static const reminderTime = 'الوقت';
  static const logReminderHint = 'إذا في شي ناقص';
  static const windDownFromBedtime = 'ساعة قبل وقت نومك';

  /// Under the reminder times: Ramadan days move them later.
  static String ramadanShift(String brief, String windDown) =>
      'برمضان: الخطة مش قبل $brief، والشاشات مش قبل $windDown';
  static const weeklyReview = 'المراجعة الأسبوعية';
  static const weeklyReviewTime = 'الجمعة ١٠:٠٠';
  static const requestPermission = 'اسمح بالتنبيهات';
  static const exactPrayers = 'تذكير الصلاة على الدقيقة';
  static const exactPrayersOn = 'مسموح: التذكير بيوصل بوقت الأذان';
  static const exactPrayersOff = 'بدون هالإذن ممكن يتأخر التذكير لحد ساعة';
  static const exactPrayersAllow = 'اسمح';
  static const requestPermissionHint = 'إذا التنبيهات مش واصلة';
  static const permissionGranted = 'التنبيهات مسموحة';
  static const permissionDenied = 'التنبيهات مش مسموحة، فعّلها من إعدادات الجهاز';

  // الفلوس
  static const moneySection = 'الفلوس';
  static const usdRate = 'سعر الدولار';
  static const noRate = 'مش محدّد';
  static String rateValue(String v) => '$v ج.م';
  static const rateSaved = 'انحفظ السعر';
  static const limits = 'الحدود الشهرية';
  static String limitsCount(int n) => n == 0 ? 'بلا حدود' : categories(n);
  static const limitsSaved = 'انحفظت الحدود';

  // المظهر
  static const appearanceSection = 'المظهر';
  static const haptics = 'الاهتزاز';
  static const hapticsHint = 'اهتزاز خفيف لما تسجّل';

  // البيانات
  static const dataSection = 'البيانات';
  static const exportCsv = 'صدّر بياناتك (CSV)';
  static const exportHint = 'أيام، مصاريف ودخل، لتحفظها بـ Drive أو Excel';
  static const exportUnavailable = 'التصدير مش جاهز لهلأ';
  static const exportFailed = 'ما زبط التصدير، جرّب كمان مرة';
  static const exportOffline =
      'ما قدرنا نوصل للسيرفر، فما صدّرنا شي: الملف كان رح يكون فيه بس اللي على جهازك. تأكد من النت وجرّب كمان مرة';

  // المزامنة
  static const syncSection = 'المزامنة';
  static const syncNow = 'زامن هلأ';
  static const syncAllGood = 'كل تسجيلاتك وصلت للسيرفر';
  static const deadLettersTitle = 'تسجيلات ما قبلها السيرفر';
  static const retry = 'جرّب كمان مرة';
  static const discard = 'احذفه';
  static const discarded = 'انحذف التسجيل';
  static String deadLetterTitle(String table, bool delete) =>
      '${delete ? 'حذف من' : 'حفظ بـ'} ${tableName(table)}';
  static String tableName(String t) => switch (t) {
    'days' => 'الأيام',
    'expenses' => 'المصاريف',
    'income' => 'الدخل',
    'tasks' => 'المهام',
    'item_progress' => 'الخطة',
    'profiles' => 'الإعدادات',
    'weekly_reviews' => 'المراجعات',
    _ => t,
  };

  // حول
  static const aboutSection = 'حول';
  static const appName = 'دأب';

  /// Keep in sync with `version:` in pubspec.yaml (no package_info dep).
  /// Dots, not "٫": it's a version number, not a decimal.
  static const appVersion = '٢.٠.٠';
  static const versionLabel = 'الإصدار';
  static const aboutLine = 'يوم ورا يوم، بدون ما تفوّت مرتين.';

  // تسجيل خروج
  static const signOut = 'تسجيل خروج';
  static const signOutChecking = 'عم نتأكد من المزامنة…';
  static const signOutConfirmTitle = 'أكيد بدك تطلع؟';
  static const signOutConfirmBody = 'رح ينمسح الكاش من الجهاز. كل شي متزامن محفوظ عالسيرفر.';
  static String signOutPendingBody(int n) =>
      '${writes(n)} لسا ما تزامنوا. رح يضلّوا عالجهاز ويتزامنوا لما ترجع تدخل بنفس الحساب، بس ما رح يبينوا لحدا تاني.';
  static const signOutConfirm = 'اطلع';
  static const stay = 'خليني';
  static const signOutFailed = 'ما زبط تسجيل الخروج';

  // الخصوصية والأمان (WS-Q: app lock, backup, delete account)
  static const privacySection = 'الخصوصية والأمان';
  static const appLock = 'قفل بالبصمة';
  static const appLockHint = 'لما تفتح التطبيق، وبعد ٥ دقايق برّا';
  static const appLockUnavailable = 'جهازك ما فيه بصمة ولا قفل شاشة';
  static const appLockReason = 'افتح دأب';
  static const appLockConfirmReason = 'أكّد إنك إنت لتفعّل القفل';
  static const appLockLocked = 'دأب مقفول';
  static const appLockUnlock = 'افتح';

  static const backup = 'نسخة احتياطية';
  static const backupHint = 'ملف واحد فيه كل بياناتك من السيرفر';
  static const restore = 'رجّع من نسخة احتياطية';
  static const restoreHint = 'بيدمج الملف مع بياناتك، ما بيمسح شي';
  static const backupOffline = 'ما قدرنا نوصل للسيرفر، جرّب لما يرجع النت';
  static const backupFailed = 'ما زبطت النسخة الاحتياطية، جرّب كمان مرة';
  static const restoreBadFile = 'هالملف مش نسخة احتياطية من دأب';
  static const restoreFailed = 'ما زبط الاسترجاع، جرّب كمان مرة';
  static String restored(int n) => 'رجّعنا ${writes(n)}';
  static const backupSubject = 'نسخة احتياطية من دأب';

  static const deleteAccount = 'احذف حسابي';
  static const deleteAccountHint = 'بيمسح كل بياناتك من السيرفر ومن الجهاز';
  static const deleteAccountTitle = 'حذف الحساب نهائي';
  static const deleteAccountBody =
      'رح ينمسح حسابك وكل شي سجّلته: الأيام، المصاريف، الدخل، المهام والخطة. ما في رجعة. إذا بدك نسخة، اعمل نسخة احتياطية قبل.';
  static const deleteAccountConfirmWord = 'احذف';
  static const deleteAccountTypeHint = 'اكتب «احذف» لتأكّد';
  static const deleteAccountConfirm = 'احذف كل شي';
  static const deleteAccountOffline = 'ما قدرنا نوصل للسيرفر، ما انحذف شي. جرّب لما يرجع النت';
  static const deleteAccountFailed = 'ما زبط الحذف، ما انحذف شي. جرّب كمان مرة';

  /// Badge of the demo build (`--dart-define=DEMO=true`, fake data).
  static const demoBadge = 'تجريبي';
  static const demoBadgeSemantics = 'نسخة تجريبية ببيانات وهمية';

  // Counted nouns
  static String writes(int n) => _plural(n, 'تسجيل', 'تسجيلين', 'تسجيلات');
  static String categories(int n) => _plural(n, 'نوع', 'نوعين', 'أنواع');
}
