import 'strings_ar.dart';

/// Arabic strings used inside the design-system components (semantics
/// labels, default messages). Screens pass their own copy; these are only
/// the defaults and the TalkBack wording.
abstract final class DsStrings {
  static const loading = S.loading;
  static const retry = S.retry;
  static const undo = S.undo;
  static const delete = S.delete;
  static const loadError = 'ما قدرنا نجيب البيانات.';
  static const empty = 'لسا ما في شي هون.';
  static const offline = 'محفوظ على جهازك. بيترفع لما يرجع النت.';
  static String offlinePending(int n) => '${arNum(n)} تسجيلات بانتظار النت. محفوظة على جهازك.';
  static const seeAll = 'كلها';
  static const itsTimeNow = 'وقتها هلأ';
  static const appMark = 'دأب';

  // Stepper.
  static const increase = 'زيد';
  static const decrease = 'نقّص';

  // Keypad.
  static const backspace = 'امسح';
  static const backspaceHint = 'ضغط مطوّل بيمسح الرقم كلّه';
  static const decimalPoint = 'فاصلة';
  static String amount(String value, String unit) =>
      unit.isEmpty ? 'المبلغ $value' : 'المبلغ $value $unit';

  // Prayer chip.
  static String prayer(String name, String time) => 'صلاة $name، الساعة $time';
  static const prayerUpcoming = 'لسا ما دخل وقتها';
  static const prayerNext = 'دخل وقتها، مش مسجّلة';
  static const prayerMissed = 'ما انسجلت';
  static const prayerDoneOnTime = 'مسجّلة بوقتها';
  static const prayerDoneLate = 'مسجّلة، متأخرة';
  static const prayerHintLog = 'اضغط مرتين للتسجيل';
  static const prayerHintUnlog = 'اضغط مرتين لإلغاء التسجيل';
  static const details = 'التفاصيل';

  // Toggle / habit.
  static const done = 'مسجّل';
  static const notDone = 'مش مسجّل';
}
