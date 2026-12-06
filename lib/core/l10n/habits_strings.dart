import 'digits.dart';

/// Custom yes/no habits (B12): Settings, the Today tiles and Stats.
abstract final class HabitsStrings {
  // Settings
  static const sectionTitle = 'عاداتي';
  static const sectionHint = 'لحد ٥ عادات تبعك، بتطلع على اليوم بأيامها.';
  static const add = 'أضف عادة';
  static const addTitle = 'عادة جديدة';
  static const editTitle = 'عدّل العادة';
  static const fieldHint = 'مثلاً: أذكار الصباح، قراءة';
  static const save = 'حفظ';
  static const remove = 'شيلها';
  static const removed = 'انشالت. تاريخها محفوظ.';
  static const titleInvalid = 'اكتب اسم قصير (لحد ٤٠ حرف)';
  static const full = 'عندك ٥ عادات. شيل وحدة لتضيف غيرها.';
  static const none = 'لسا ما في عادات خاصة فيك.';
  static const suggestions = <String>['أذكار الصباح', 'أذكار المسا', 'قراءة', 'سورة الكهف'];

  // Schedule (weekdays + numeric target)
  static const daysLabel = 'أيامها';
  static const everyDay = 'كل يوم';

  /// Sunday first, like the program week. Index = `extract(dow)`.
  static const weekdayNames = <String>[
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
  ];
  static const countToggle = 'إلها عدد (مثلاً ١٠ صفحات)';
  static const targetLabel = 'الهدف باليوم';
  static String scheduleSummary(int weekdays, int? target) {
    final days = weekdays == 127
        ? everyDay
        : [
            for (var i = 0; i < 7; i++)
              if (weekdays & (1 << i) != 0) weekdayNames[i],
          ].join('، ');
    return target == null ? days : '$days · ${arNum(target)} باليوم';
  }

  // Today tile
  static const tileDone = 'تمّ';
  static const tileNotYet = 'لسا';
  static String semantics(String title, {required bool done}) =>
      '$title، ${done ? 'تمّ اليوم' : 'لسا اليوم'}';
  static const hintToggle = 'اضغط لتعلّمها';
  static String countValue(int count, int target) => '${arNum(count)}/${arNum(target)}';
  static String countSemantics(String title, int count, int target) =>
      '$title، ${arNum(count)} من ${arNum(target)} اليوم';
  static const hintCount = 'اضغط لتزيد واحد، اضغط مطوّل لتنقّص';
  static const decrease = 'نقّص واحد';

  // Stats
  static const statsTitle = 'عاداتي';
  static String weekCount(int done, [int due = 7]) => '${arNum(done)} من ${arNum(due)}';
}

/// Gentle milestones (D2): one calm line, shown once, listed in Stats.
abstract final class MilestoneStrings {
  static const listTitle = 'محطات';
  static const ok = 'تمام';
  static const cardLabel = 'محطة';

  static const fajrWeek = 'أسبوع كامل الفجر بوقته.';
  static const prayersWeek = 'أسبوع كامل الخمس صلوات.';
  static const quran30 = '٣٠ يوم فيهم قرآن.';
  static const gymWeek = 'أول أسبوع جيم كامل.';
  static const gymChain7 = '٧ أيام جيم ورا بعض.';
  static const moneyMonth = 'شهر كامل وانت مسجّل مصاريفك.';
  static const logged30 = '٣٠ يوم سجّلت فيهم يومك.';

  static const fajrWeekSub = 'خطوة صغيرة كل يوم، وهي صارت عادة.';
  static const prayersWeekSub = 'سبعة أيام ورا بعض. نكمّل بهدوء.';
  static const quran30Sub = 'شوي شوي، والرصيد عم يكبر.';
  static const gymWeekSub = 'جسمك رح يشكرك.';
  static const gymChain7Sub = 'ولا تنسى أيام الراحة كمان.';
  static const moneyMonthSub = 'هلأ صار عندك صورة حقيقية لفلوسك.';
  static const logged30Sub = 'هيك بيتبنى الدأب.';
}

/// Comeback flow (D3): after 3+ quiet days, a welcome without blame.
abstract final class ComebackStrings {
  static const title = 'أهلين فيك من جديد';
  static String body(int days) =>
      'آخر تسجيل كان من ${_days(days)}. عادي، بتصير. الأيام اللي فاتت ما بتمحي اللي قبلها.';
  static const offer = 'نبدأ بنص الكمية لأسبوع؟ بعدها بنرجع للعادي.';
  static const accept = 'يلا، نص الكمية';
  static const decline = 'لا، كمّل عادي';
  static const accepted = 'تمام. أسبوع رجوع بنص الكمية.';

  static const weekTitle = 'أسبوع الرجوع';
  static String weekLeft(int days) => days <= 1 ? 'آخر يوم' : 'باقي ${_days(days)}';
  static String quranHalf(int pages) => 'قرآن: ${_pages(pages)} باليوم';
  static String gymHalf(int days) => 'جيم: ${_gymDays(days)} بالأسبوع';
  static const weekNote = 'نص الكمية بس، المهم ما تنقطع.';
  static const endEarly = 'رجعت للعادي';

  static String _days(int n) => switch (n) {
    1 => 'يوم',
    2 => 'يومين',
    _ when n % 100 >= 3 && n % 100 <= 10 => '${arNum(n)} أيام',
    _ => '${arNum(n)} يوم',
  };

  static String _pages(int n) => switch (n) {
    1 => 'صفحة',
    2 => 'صفحتين',
    _ when n % 100 >= 3 && n % 100 <= 10 => '${arNum(n)} صفحات',
    _ => '${arNum(n)} صفحة',
  };

  static String _gymDays(int n) => switch (n) {
    0 => 'راحة',
    1 => 'مرة',
    2 => 'مرتين',
    _ => '${arNum(n)} مرات',
  };
}
