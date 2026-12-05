import 'digits.dart';
import 'plural.dart';

/// Quran position / khatma (F5) and hifz (F6).
abstract final class QuranStrings {
  // Khatma
  static const khatma = 'الختمة';
  static const setPosition = 'أنا فين؟';
  static const setPositionTitle = 'أنا في صفحة…';
  static const pageHint = 'من ١ لـ ٦٠٤';
  static const savePosition = 'حفظ';
  static const notSet = 'حدّد وين وصلت بالمصحف، وبنحسبلك إمتى تخلص.';
  static const noPace = 'اقرأ كم يوم وبنقلك إمتى تخلص';
  static String page(int page) => 'صفحة ${arNum(page)}';
  static String pageOf(int page) => 'صفحة ${arNum(page)} من ${arNum(604)}';
  static String percent(int p) => arNum('$p%');
  static String finishBy(DateTime d) => 'تخلص تقريباً ${shortDate(d)}';
  static String pace(double perDay) =>
      'معدّلك ${ArNouns.page.count(perDay.round().clamp(1, 604))} باليوم';
  static String khatmasDone(int n) => n == 1 ? 'ختمة وحدة خلصت' : '${arNum(n)} ختمات خلصت';
  static String startedOn(DateTime d) => 'بدأت ${shortDate(d)}';
  static String khatmaSemantics(int page, int percent) =>
      'الختمة، صفحة ${arNum(page)}، ${arNum('$percent%')}';
  static const newKhatma = 'ختمة جديدة! ما شاء الله';

  // Hifz
  static const hifz = 'الحفظ';
  static const hifzNote = 'اختياري: وين وصلت بالحفظ هالأسبوع';
  static const surah = 'السورة';
  static const pickSurah = 'اختار السورة';
  static const newLines = 'أسطر جديدة';
  static const reviewWeek = 'أسبوع مراجعة؟';
  static const reviewWeekNote = 'بدون حفظ جديد، تثبيت بس';
  static const history = 'الأسابيع اللي فاتت';
  static const reviewShort = 'مراجعة';
  static String linesShort(int n) => '${arNum(n)} سطر';
  static String surahLabel(int n) => '${arNum(n)}. ${surahName(n)}';

  static String surahName(int n) => (n >= 1 && n <= surahs.length) ? surahs[n - 1] : '';

  static const _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', //
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  static String shortDate(DateTime d) => '${arNum(d.day)} ${_months[d.month - 1]}';

  /// The 114 surahs in mushaf order.
  static const surahs = [
    'الفاتحة', 'البقرة', 'آل عمران', 'النساء', 'المائدة', 'الأنعام', //
    'الأعراف', 'الأنفال', 'التوبة', 'يونس', 'هود', 'يوسف', //
    'الرعد', 'إبراهيم', 'الحجر', 'النحل', 'الإسراء', 'الكهف', //
    'مريم', 'طه', 'الأنبياء', 'الحج', 'المؤمنون', 'النور', //
    'الفرقان', 'الشعراء', 'النمل', 'القصص', 'العنكبوت', 'الروم', //
    'لقمان', 'السجدة', 'الأحزاب', 'سبأ', 'فاطر', 'يس', //
    'الصافات', 'ص', 'الزمر', 'غافر', 'فصلت', 'الشورى', //
    'الزخرف', 'الدخان', 'الجاثية', 'الأحقاف', 'محمد', 'الفتح', //
    'الحجرات', 'ق', 'الذاريات', 'الطور', 'النجم', 'القمر', //
    'الرحمن', 'الواقعة', 'الحديد', 'المجادلة', 'الحشر', 'الممتحنة', //
    'الصف', 'الجمعة', 'المنافقون', 'التغابن', 'الطلاق', 'التحريم', //
    'الملك', 'القلم', 'الحاقة', 'المعارج', 'نوح', 'الجن', //
    'المزمل', 'المدثر', 'القيامة', 'الإنسان', 'المرسلات', 'النبأ', //
    'النازعات', 'عبس', 'التكوير', 'الانفطار', 'المطففين', 'الانشقاق', //
    'البروج', 'الطارق', 'الأعلى', 'الغاشية', 'الفجر', 'البلد', //
    'الشمس', 'الليل', 'الضحى', 'الشرح', 'التين', 'العلق', //
    'القدر', 'البينة', 'الزلزلة', 'العاديات', 'القارعة', 'التكاثر', //
    'العصر', 'الهمزة', 'الفيل', 'قريش', 'الماعون', 'الكوثر', //
    'الكافرون', 'النصر', 'المسد', 'الإخلاص', 'الفلق', 'الناس',
  ];
}
