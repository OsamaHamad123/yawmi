import 'digits.dart';

/// Arabic strings of the Hijri date (02-features F3) and Ramadan mode (F4).
/// Tone (04-brand): short, warm, never guilt.
abstract final class RamadanStrings {
  // Hijri date (header). Egyptian/Levantine everyday names.
  static const hijriMonths = [
    'محرّم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوّال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  /// "٢٤ جمادى الآخرة ١٤٤٨".
  static String hijriDate(int day, int month, int year) =>
      '${arNum(day)} ${hijriMonths[month - 1]} ${arNum(year)}';

  /// Header caption: "٢٤ جمادى الآخرة ١٤٤٨ · الأسبوع ١ · المرحلة ١".
  static String headerLine(String hijri, String rest) => '$hijri · $rest';

  // Today card
  static const cardTitle = 'رمضان كريم';
  static String cardTitleDay(int day) => 'رمضان · اليوم ${arNum(day)}';
  static const suhoor = 'السحور';
  static const suhoorHint = 'لحد الفجر';
  static const iftar = 'الفطار';
  static const iftarHint = 'مع المغرب';
  static const tarawih = 'التراويح';
  static const tarawihDone = 'صلّيت';
  static const tarawihNotYet = 'لسا';
  static String tarawihSemantics({required bool done}) =>
      done ? 'التراويح، صلّيتها' : 'التراويح، لسا. اضغط لتسجّلها';
  static String quranTarget(int done, int target) =>
      'الورد: ${arNum(done)} من ${arNum(target)} صفحات';
  static String gymAfterIftar(String time) => 'الجيم بعد الفطار، من $time، وأخف شوي';
  static String suhoorSemantics(String time) => 'السحور لحد الفجر الساعة $time';
  static String iftarSemantics(String time) => 'الفطار مع المغرب الساعة $time';

  // Notifications
  static const suhoorTitle = 'وقت السحور';
  static String suhoorBody(String fajr) => 'الفجر الساعة $fajr. تسحّر واشرب مية';
  static const iftarTitle = 'المغرب · وقت الفطار';

  // Settings
  static const section = 'التاريخ الهجري ورمضان';
  static const hijriAdjust = 'تعديل التاريخ الهجري';
  static const hijriAdjustHint = 'لو الهلال اتشاف يوم قبل أو بعد';
  static String adjustValue(int days) => switch (days) {
    0 => 'بدون تعديل',
    > 0 => '+${arNum(days)} ${days == 1 ? 'يوم' : 'يومين'}',
    _ => '−${arNum(-days)} ${days == -1 ? 'يوم' : 'يومين'}',
  };
  static String adjustPreview(String hijri) => 'اليوم: $hijri';
  static const mode = 'وضع رمضان';
  static const modeAuto = 'تلقائي';
  static const modeOn = 'شغّال';
  static const modeOff = 'مطفي';
  static const modeHint = 'تلقائي = بيشتغل لما يهلّ رمضان';
  static const suhoorReminder = 'تذكير السحور';
  static String suhoorReminderHint(int minutes) => 'قبل الفجر بـ ${arNum(minutes)} دقيقة';
  static const quranTargetSetting = 'ورد القرآن برمضان';
  static String quranTargetValue(int pages) =>
      pages == 0 ? 'زي العادة' : '${arNum(pages)} صفحات باليوم';
  static const quranTargetHint = '١٠ = نص ختمة، ٢٠ = ختمة كاملة';
}
