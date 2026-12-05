import 'digits.dart';

/// Arabic strings for the today feature.
abstract final class TodayStrings {
  static const title = 'اليوم';

  // Date header
  static const previousDay = 'اليوم اللي قبل';
  static const nextDay = 'اليوم اللي بعد';
  static const todayBadge = 'اليوم';
  static String weekPhase(int week, int phase) => 'الأسبوع ${arNum(week)} · المرحلة ${arNum(phase)}';

  // Prayers
  static const prayersTitle = 'الصلاة';
  static const fajr = 'الفجر';
  static const dhuhr = 'الظهر';
  static const asr = 'العصر';
  static const maghrib = 'المغرب';
  static const isha = 'العشاء';
  static const nextPrayer = 'الجاية';

  // Habits
  static const habitsTitle = 'العادات';
  static const quranPages = 'القرآن (صفحات)';
  static const gym = 'الجيم';
  static const sleepWakeTitle = 'النوم والصحيان';
  static const wokeAt = 'صحيت';
  static const sleptAt = 'نمت';
  static const wakeNow = 'صحيت هلأ';
  static const sleepNow = 'رايح أنام';
  static const noTime = '--:--';
  static const focusSessions = 'جلسات تركيز';
  static const englishMinutes = 'إنجليزي (دقايق)';
  static const decrease = 'نقّص';
  static const increase = 'زيد';
  static const sleepSavedOnYesterday = 'انحفظ النوم على مبارح (قبل ٥ الصبح)';

  // Quick expense
  static const expenseTitle = 'مصروف سريع';
  static const amountHint = 'كم دفعت؟';
  static const noteHint = 'ملاحظة (اختياري)';
  static const pickCategoryHint = 'اكتب المبلغ واضغط على النوع';
  static const invalidAmount = 'اكتب المبلغ أول';
  static const expenseDeleted = 'انحذف المصروف';
  static const noExpenses = 'ما صرفت شي لهلأ';
  static const dayTotal = 'مجموع اليوم';
  static const deleteExpense = 'احذف';

  static const categoryFood = 'أكل';
  static const categoryCoffee = 'قهوة';
  static const categoryTransport = 'مواصلات';
  static const categorySubs = 'اشتراكات';
  static const categoryWife = 'الزوجة';
  static const categoryClothes = 'لبس';
  static const categoryOuting = 'طلعة';
  static const categoryTools = 'أدوات';
  static const categoryOther = 'غيره';

  static const currencyEgp = 'جنيه';
  static const currencyUsd = 'دولار';

  /// `50 ج.م` / `$12.5` — trailing `.0` dropped so the list stays calm.
  static String money(double amount, {required bool usd}) {
    final v = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
    return usd ? '\$${arNum(v)}' : '${arNum(v)} ج.م';
  }
}
