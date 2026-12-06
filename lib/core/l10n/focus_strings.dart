import 'digits.dart';
import 'plural.dart';

/// Focus timer (E1) + distraction notepad (E3).
abstract final class FocusStrings {
  static const title = 'جلسة تركيز';
  static const close = 'سكّر';

  // Setup
  static const goalLabel = 'هدف الجلسة';
  static const goalHint = 'شو بدك تخلّص بهالجلسة؟ (سطر واحد)';
  static String useMainTask(String task) => 'مهمة اليوم: $task';
  static const durationLabel = 'المدة';
  static String minutes(int n) => '${arNum(n)} د';
  static String weekTarget(int week, int minutes) =>
      'مدة الأسبوع ${arNum(week)} بالخطة: ${arNum(minutes)} د';
  static String todayCount(int done, int target) =>
      'اليوم: ${arNum(done)} من ${arNum(target)} ${target == 1 ? 'جلسة' : 'جلسات'}';
  static const start = 'ابدأ';
  static const protocol = 'الموبايل بأوضة تانية، ماية جنبك، حاجة وحدة بس.';
  static const durationSemantics = 'مدة الجلسة بالدقايق';

  // Running
  static const noGoal = 'بلا هدف مكتوب';
  static String endsAt(String clock) => 'بتخلص الساعة $clock';
  static const pause = 'وقّف مؤقتًا';
  static const resume = 'كمّل';
  static const stop = 'ألغِ الجلسة';
  static const paused = 'موقّفة';
  static String remainingSemantics(int minutes) => 'باقي ${ArNouns.minute.count(minutes)}';
  static const distraction = 'فكرة/مشتت';
  static const distractionHint = 'اكتبها وارجع لشغلك';
  static const distractionSaved = 'انكتبت، ارجع لشغلك';
  static const save = 'حفظ';

  // Stop confirmation
  static const stopTitle = 'تلغي الجلسة؟';
  static const stopBody = 'الجلسة الملغية ما بتنحسب. إذا اتقطعت، ابدأ وحدة جديدة.';
  static const stopConfirm = 'ألغِها';
  static const keepGoing = 'لا، كمّل';

  // Done
  static const doneTitle = 'خلصت الجلسة ✓';
  static String doneBody(int sessionsToday) =>
      'انحسبت. اليوم: ${ArNouns.session.count(sessionsToday)}';
  static const breakHint = 'بريك ١٠ د بعيد عن الموبايل: قوم، ماية، تمطّى.';
  static const newSession = 'جلسة جديدة';

  // Distraction list
  static const distractionsTitle = 'ورقة المشتتات';
  static const distractionsEmpty = 'ما في شي مكتوب';
  static const copy = 'انسخ';
  static const copied = 'انسخت';
  static const clear = 'امسح الكل';
  static const cleared = 'انمسحت';

  // Today tile while a session runs
  static String tileRunning(int minutesLeft) => 'باقي ${arNum(minutesLeft)} د';
  static const tilePaused = 'موقّفة';
  static const openTimer = 'افتح التايمر';

  // Notifications
  static const channelRunning = 'جلسة التركيز الشغّالة';
  static const channelRunningDesc = 'العدّاد وقت الجلسة';
  static const channelDone = 'خلصت جلسة التركيز';
  static const channelDoneDesc = 'تنبيه لما تخلص الجلسة';
  static String notifRunningTitle(String goal) => 'تركيز: $goal';
  static String notifPausedBody(int minutesLeft) => 'موقّفة · باقي ${arNum(minutesLeft)} د';
  static const notifDoneBody = 'انحسبت الجلسة. بريك ١٠ د بعيد عن الموبايل.';

  /// "٩:٥٠" (12-hour, no AM/PM: the context is "in the next hour").
  static String clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return arNum('$h:${t.minute.toString().padLeft(2, '0')}');
  }

  /// "٢٤:٠٩" countdown (minutes:seconds; minutes may exceed 59).
  static String countdown(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    final m = s ~/ 60;
    return arNum('${m.toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}');
  }
}

/// English daily check (K2): 3 yes/no blocks from the English plan.
abstract final class EnglishStrings {
  static const sheetTitle = 'الإنجليزي اليوم';
  static const shadowing = 'شادوينج';
  static const shadowingHint = 'قلّد مقطع قصير، ١٠ د';
  static const roleplay = 'رول بلاي';
  static const roleplayHint = 'سيناريو الأسبوع مع Claude، صوت';
  static const writing = 'كتابة';
  static const writingHint = 'إيميل أو proposal قصير وصحّحه';
  static const doneMark = 'عملته ✓';
  static const notYet = 'لسا';
  static String tileValue(int done, int total) => '${arNum(done)}/${arNum(total)}';
  static const tileCaption = 'تمارين';
  static String semantics(int done, int total) =>
      'الإنجليزي، ${arNum(done)} من ${arNum(total)} تمارين';
  static const hintOpen = 'اضغط مرتين لتفتح التمارين';
  static String checkSemantics(String name, {required bool done}) =>
      '$name، ${done ? 'معمول' : 'مش معمول'}';
}
