import 'digits.dart';
import 'quran_strings.dart';

/// Arabic strings for client hours and outreach (plan v3).
abstract final class WorkStrings {
  /// "٣ ديسمبر" under a session in the recent list.
  static String sessionDate(DateTime d) => QuranStrings.shortDate(d);

  static const title = 'الشغل';
  static const today = 'الشغل اليوم';
  static const noClient = 'ضيف عميلك وابدأ عدّ الساعات';
  static const start = 'ابدأ الشغل';
  static const stop = 'وقّف وسجّل';
  static const discard = 'ألغي العدّاد';
  static const pickClient = 'شغّال على مين؟';

  /// `١:٣٠` (hours:minutes).
  static String hm(int minutes) =>
      arNum('${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}');

  static String hoursToday(int minutes) => 'اليوم ${hm(minutes)} ساعة';
  static String runningFor(String client, int minutes) => 'شغّال على $client · ${hm(minutes)}';
  static String owedLine(String hours, String? money) =>
      money == null ? 'مش مفوتر: $hours ساعة' : 'مش مفوتر: $hours ساعة · $money';
  static String saved(String client, int minutes) => 'سجّلت ${hm(minutes)} ساعة لـ$client';

  // Outreach
  static const outreach = 'تواصل اليوم';
  static const outreachHint = 'عرض، رسالة، أو متابعة';
  static String outreachOf(int n, int target) => '${arNum(n)}/${arNum(target)}';
  static const outreachAdd = 'زيد تواصل';
  static const outreachRemove = 'نقّص تواصل';

  // Sheet
  static const clients = 'العملاء';
  static const addClient = 'عميل جديد';
  static const editClient = 'عدّل العميل';
  static const clientName = 'الاسم';
  static const hourlyRate = 'سعر الساعة (اختياري)';
  static const archive = 'خبّيه';
  static const save = 'احفظ';
  static const addHours = 'ضيف ساعات نسيتها';
  static const howLong = 'قديش؟';
  static const which = 'لمين؟';
  static const whenDay = 'إمتى؟';
  static const todayChip = 'اليوم';
  static const yesterdayChip = 'مبارح';
  static const billed = 'فوترت';
  static const billedDone = 'تمام، الساعات صارت على فاتورة';
  static const recent = 'آخر الجلسات';
  static const deleteSession = 'احذف الجلسة';
  static String sessionLine(String client, int minutes) => '$client · ${hm(minutes)}';

  // Timer notification
  static const channelRunning = 'عدّاد الشغل';
  static const channelRunningDesc = 'تنبيه ثابت وإنت شغّال على عميل، فيه زر توقّف منه';
  static String notifRunningTitle(String client) => 'شغّال على $client';
  static const notifRunningBody = 'العدّاد ماشي. لما تخلص، وقّف من هون';
  static String notifPausedTitle(String client) => 'استراحة · $client';
  static String notifPausedBody(int minutes) => 'اشتغلت ${hm(minutes)} ساعة لهلأ';
  static const notifStop = 'وقّف وسجّل';
  static const notifPause = 'استراحة';
  static const notifResume = 'كمّل';
  static String notifCheckTitle(String client) => 'لسا شغّال على $client؟';
  static String notifCheckBody(int hours) => switch (hours) {
    2 => 'صارلك ساعتين. إذا خلصت، وقّف العدّاد',
    _ => 'صارلك ${arNum(hours)} ساعات. إذا خلصت، وقّف العدّاد',
  };
  static const notifCapTitle = 'العدّاد وصل ٨ ساعات';
  static const notifCapBody =
      'أكتر من هيك ما بينحسب. وقّفه، وإذا اشتغلت أقل احذف الجلسة وضيف الوقت الصح';
  static String notifSaved(int minutes) => 'انحفظ ${hm(minutes)} ساعة';
  static const notifSavedCapped =
      'انحفظ ٨ ساعات، الحد الأعلى للعدّاد. إذا اشتغلت أقل عدّلها من التطبيق';
  static const paused = 'استراحة';
  static const resume = 'كمّل الشغل';
  static String pausedFor(String client, int minutes) => 'استراحة · $client · ${hm(minutes)}';

  // 21:30 nudge
  static String nudgeLine(String client) => 'اشتغلت على $client اليوم؟';
}
