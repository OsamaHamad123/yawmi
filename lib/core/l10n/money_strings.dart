import 'digits.dart';

/// Arabic strings for the money feature (and the CSV export share sheet,
/// which has no strings file of its own).
abstract final class MoneyStrings {
  static const title = 'الفلوس';

  // Totals
  static const last30Days = 'آخر ٣٠ يوم';
  static const spentEgp = 'صرفت بالجنيه';
  static const spentUsd = 'صرفت بالدولار';
  static String approxTotalEgp(String v) => '≈ المجموع ${arNum(v)} ج.م';
  static const noRateHint = 'حط سعر الدولار من الإعدادات لتشوف المجموع بعملة وحدة';

  // Categories
  static const byCategory = 'وين راحت المصاري';
  static const noExpenses = 'ما في مصاريف بآخر ٣٠ يوم';
  static const catFood = 'أكل';
  static const catCoffee = 'قهوة';
  static const catTransport = 'مواصلات';
  static const catSubs = 'اشتراكات';
  static const catWife = 'المدام';
  static const catClothes = 'لبس';
  static const catOuting = 'طلعات';
  static const catTools = 'أدوات';
  static const catOther = 'غيره';

  // Salary card
  static const salary = 'الراتب';
  static const thisMonth = 'هالشهر';
  static const incomeThisMonth = 'دخلك';
  static const spendThisMonth = 'صرفك';
  static const remaining = 'الباقي';

  // Income
  static const income = 'الدخل';
  static const addIncome = 'ضيف دخل';
  static const noIncome = 'ما في دخل مسجّل لهلأ';
  static const amount = 'المبلغ';
  static const note = 'ملاحظة (اختياري)';
  static const date = 'التاريخ';
  static const invalidAmount = 'اكتب مبلغ صحيح';
  static const incomeDeleted = 'انحذف الدخل';
  static const srcFriend = 'صاحبي';
  static const srcOwnClient = 'عميل خاص';
  static const srcRetainer = 'عقد شهري';
  static const srcHourly = 'بالساعة';
  static const srcOther = 'غيره';

  // Export (share sheet)
  static const exportSubject = 'بيانات يومي';
  static const exportText = 'نسخة من أيامك ومصاريفك ودخلك (CSV)';
}
