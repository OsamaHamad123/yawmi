import 'digits.dart';

/// Arabic strings of the day ritual (02-features E2 Shutdown + Tomorrow
/// card, B7 main task, B10 energy, B11 note) and the anti-nag prompt (L5).
/// Tone (04-brand): short, warm, never guilt.
abstract final class RitualStrings {
  // NowCard (evening)
  static const shutdownTitle = 'سكّر يومك';
  static const startFocus = 'ابدأ جلسة تركيز عليها';
  static const whenQuestion = 'إمتى؟ (بيوصلك تذكير)';
  static const slotAfterFajr = 'بعد الفجر';
  static const slotMorning = 'الساعة ٩';
  static const slotAfterDhuhr = 'بعد الظهر';
  static const slotAfterAsr = 'بعد العصر';
  static const slotAfterMaghrib = 'بعد المغرب';
  static const makeMainTaskTitle = 'خلّيها المهمة الأساسية';
  static const makeMainTaskToday = 'لليوم';
  static const makeMainTaskTomorrow = 'لبكرة';
  static const madeMainTaskToday = 'صارت مهمة اليوم';
  static const madeMainTaskTomorrow = 'صارت مهمة بكرة';
  static const makeMainTaskHint = 'ضغطة مطوّلة: خلّيها مهمة اليوم';
  static const shutdownSubtitle = 'دقيقتين: شو صار اليوم، وشو أهم شي بكرة';
  static String shutdownSubtitleTask(String task) => 'مهمة اليوم: $task';
  static const shutdownCta = 'بطاقة بكرة';
  static const shutdownLater = 'مش الليلة';

  // Shutdown sheet
  static const sheetTitle = 'سكّر يومك';
  static String stepOf(int step, int total) => '${arNum(step)} من ${arNum(total)}';
  static const todayDoneQuestion = 'المهمة الأساسية اتعملت؟';
  static const todayDoneYes = 'إيه، خلصت';
  static const todayDoneNo = 'لا، لسا';
  static const tomorrowQuestion = 'شو أهم شي بكرة؟';
  static const tomorrowHint = 'مهمة وحدة، سطر واحد';
  static const fromThisWeek = 'من هالأسبوع';
  static const energyQuestion = 'كيف كانت طاقتك اليوم؟';
  static const energyOptional = 'اختياري';
  static const next = 'التالي';
  static const back = 'رجوع';
  static const skip = 'تخطّى';
  static const finish = 'خلصت';
  static String savedTomorrow(String task) => 'بكرة: $task';
  static const savedNoTask = 'سكّرت يومك. تصبح على خير';

  // Energy (B10): 1..5
  static const energyTitle = 'الطاقة';
  static const energyLabels = ['مستنزف', 'تعبان', 'عادي', 'منيح', 'فُل'];
  static String energyLabel(int v) => energyLabels[(v - 1).clamp(0, 4)];
  static String energySemantics(int v) => 'الطاقة ${arNum(v)} من ٥، ${energyLabel(v)}';

  // Main task on Today (B7)
  static const mainTaskTitle = 'المهمة الأساسية';
  static const mainTaskEmpty = 'شو أهم شي اليوم؟';
  static const mainTaskEmptyPast = 'ما كان في مهمة أساسية';
  static const mainTaskSet = 'حدّدها';
  static const mainTaskSheetTitle = 'مهمة اليوم الأساسية';
  static const mainTaskSave = 'احفظ';
  static const mainTaskClear = 'امسحها';
  static const markDone = 'خلصت المهمة';
  static const markUndone = 'لسا ما خلصت';
  static String mainTaskSemantics(String task, {required bool done}) =>
      'المهمة الأساسية: $task، ${done ? 'خلصت' : 'لسا'}';
  static const mainTaskDoneToast = 'المهمة الأساسية خلصت ✓';

  // Note (B11)
  static const noteHint = 'ملاحظة اليوم…';
  static const noteLabel = 'ملاحظة اليوم';

  // Anti-nag (L5)
  static const nagTitle = 'نخففه؟';
  static String nagBody(String reminder, int days) =>
      '$reminder صارله ${arNum(days)} أيام بيمرق بدون ما تفتحه.';
  static const nagMorning = 'تذكير الصبح';
  static const nagEvening = 'تذكير الليل';
  static const nagWindDown = 'تذكير النوم';
  static const nagTurnOff = 'طفّيه';
  static const nagMove = 'غيّر وقته';
  static const nagKeep = 'خليه';
  static const nagTurnedOff = 'طفّيناه. بترجّعه من الإعدادات';
}
