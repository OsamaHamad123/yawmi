import 'digits.dart';

/// Free tasks v2 (H3) and the Friday planning ritual (H6) with the weekly
/// focus it puts on top of Week (H1).
abstract final class WeekPlanStrings {
  // H1: top of Week
  static const focusTitle = 'تركيز الأسبوع';
  static String focusDone(int done, int total) => '${arNum(done)} من ${arNum(total)}';

  // H3: free tasks
  static const moveToNext = 'انقلها للأسبوع الجاي';
  static const movedToNext = 'انتقلت للأسبوع الجاي';

  // H6: planning steps of the check-in
  static const focusNote = 'اختار ٢ أو ٣. بيطلعوا فوق بصفحة الأسبوع.';
  static const carryTitle = 'شو بتنقل معك للجاي؟';
  static const carryNote = 'مهام لسا مفتوحة. اختار اللي بدك تكمّلها الأسبوع الجاي.';
}
