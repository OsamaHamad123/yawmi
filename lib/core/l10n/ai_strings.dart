import 'digits.dart';

/// Claude's side of the app (lib/features/ai): the plan for today, insight
/// cards, plan changes and "اسأل دأب".
abstract final class AiStrings {
  static const from = 'من Claude';
  static const todayPlan = 'خطة اليوم';
  static const nudge = 'كلمة الصبح';
  static const mainTask = 'أهم شي اليوم';
  static const useAsMainTask = 'خلّيها مهمتي';
  static const mainTaskSet = 'صارت مهمة اليوم ✓';
  static const dismiss = 'تمام';
  static const dismissSemantics = 'إخفاء ملاحظة Claude';

  // Progress: insight cards.
  static const insightsTitle = 'لاحظ Claude';
  static const insightHide = 'إخفاء';

  // Progress: monthly plan change.
  static const planChangeTitle = 'اقتراح على الخطة';
  static const accept = 'موافق';
  static const reject = 'لا، خلّيها';
  static String acceptAdds(int n) =>
      n == 1 ? 'بتنضاف مهمة لهالأسبوع' : 'بتنضاف ${arNum(n)} مهام لهالأسبوع';
  static const accepted = 'انضافت لهالأسبوع ✓';

  // Ask Daab.
  static const askTitle = 'اسأل دأب';
  static const askEntry = 'اسأل Claude عن بياناتك';
  static const askHint = 'مثلًا: كم صرفت على الأكل هالشهر؟';
  static const askSend = 'ابعت';
  static const askSent = 'انبعت ✓ الجواب خلال ساعتين تقريبًا';
  static const askFailed = 'ما انبعت. جرّب كمان شوي';
  static const askPending = 'عم يستنى Claude';
  static const askEmpty =
      'اسأل أي شي عن صلاتك، نومك، فلوسك أو خطتك. Claude بيقرأ بياناتك وبيجاوبك هون.';
  static const askHow = 'الجواب مش فوري: Claude بيمرّ كل ساعتين.';
  static String unread(int n) => n == 1 ? 'وصلك جواب' : 'وصلك ${arNum(n)} أجوبة';

  // Voice (quick entry).
  static const voice = 'احكيها';
  static const voiceListening = 'عم بسمع…';
  static const voiceUnavailable = 'التعرّف على الصوت مش متاح على هالجهاز';
}
