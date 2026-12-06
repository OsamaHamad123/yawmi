/// "Detect, then confirm" on the NowCard (UX audit wave C).
abstract final class WakeDetectStrings {
  static String question(String time) => 'صباح الخير. صحيت الساعة $time؟';
  static String confirm(String time) => 'أيوه، $time';
  static const other = 'لا، بوقت تاني';
}
