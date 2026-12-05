import 'dart:math';

import '../../../core/models/day_log.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/models/money_enums.dart';
import '../../../core/program/area.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../../onboarding/data/local_onboarding_repository.dart';
import '../../profile/domain/profile.dart';
import '../../roadmap/domain/roadmap_item.dart';
import '../../week/domain/task.dart';
import '../../week/domain/weekly_review.dart';
import 'demo_auth_repository.dart';
import 'demo_feature_seeder.dart';

/// Fills the (demo-only) cache with a believable month: mostly-kept prayers
/// with a few late / missed ones, Quran pages, gym days, sleep/wake times,
/// expenses, two payments and this week's plan + tasks. The newer
/// features (khatma, hifz, own habits, weekly log, week focus, money plan)
/// are seeded by [DemoFeatureSeeder].
///
/// Everything goes through the real models' `toJson`, so the cache format
/// is exactly what the repositories read. Deterministic ([seed]), so two
/// screenshot sessions look the same.
class DemoSeeder {
  DemoSeeder(this._store, {DateTime Function()? now, int seed = 7})
    : _now = now ?? DateTime.now,
      _seed = seed,
      _rnd = Random(seed),
      // Own stream for the newer day columns, so the original data (and
      // its screenshots) did not change when they were added.
      _rndExtra = Random(seed + 1);

  final LocalStore _store;
  final DateTime Function() _now;
  final int _seed;
  final Random _rnd;
  final Random _rndExtra;

  static const _uid = DemoAuthRepository.demoUserId;

  /// Days of history (Stats shows 7 / 30).
  static const historyDays = 35;

  /// Program week shown in the demo: phase 2, so most areas are active.
  static const demoWeek = 6;

  Future<void> seed() async {
    final today = Dates.logicalDate(_now());
    final start = Dates.addDays(ProgramCalendar.sundayOnOrBefore(today), -(demoWeek - 1) * 7);
    final calendar = ProgramCalendar(start);
    final weekStart = calendar.weekStart(today);

    await _store.put(
      'profile',
      'me',
      Profile(userId: _uid, displayName: 'تجريبي', programStart: start, usdEgpRate: 50).toJson(),
    );
    await _store.put(LocalOnboardingRepository.box, LocalOnboardingRepository.doneKey, {'v': true});
    await _store.putAll('areas', {for (final a in _areas) a.id: a.toJson()});
    await _seedPlan(weekStart);
    await _seedDays(today);
    await _seedMoney(today);
    await DemoFeatureSeeder(
      _store,
      today: today,
      weekStart: weekStart,
      created: _now().toUtc(),
      historyDays: historyDays,
      seed: _seed,
    ).seed();
  }

  // ------------------------------------------------------------------ plan

  static const _areas = [
    Area(id: 'religion', nameAr: 'الدين والروح', sort: 1, phaseStart: 1, color: '#0F5C55'),
    Area(id: 'health', nameAr: 'النوم والصحة', sort: 2, phaseStart: 1, color: '#2E7D5B'),
    Area(id: 'money', nameAr: 'الفلوس', sort: 3, phaseStart: 1, color: '#B7791F'),
    Area(id: 'discipline', nameAr: 'الوقت والانضباط', sort: 4, phaseStart: 2, color: '#5A4FCF'),
    Area(id: 'business', nameAr: 'الشغل والبزنس', sort: 5, phaseStart: 1, color: '#D9502F'),
    Area(id: 'english', nameAr: 'الإنجليزي', sort: 6, phaseStart: 2, color: '#1F6FB2'),
    Area(id: 'tech', nameAr: 'المهارات التقنية', sort: 7, phaseStart: 3, color: '#00796B'),
    Area(id: 'personality', nameAr: 'الشخصية والقيادة', sort: 8, phaseStart: 3, color: '#8E44AD'),
    Area(id: 'network', nameAr: 'العلاقات المهنية', sort: 9, phaseStart: 3, color: '#C0392B'),
    Area(id: 'content', nameAr: 'الهوية والمحتوى', sort: 10, phaseStart: 1, color: '#E67E22'),
  ];

  /// (area, title, how, done criteria, status) for the demo week.
  static const _items = [
    ('religion', 'الصلوات الخمس بوقتها', 'نبّه قبل الأذان بـ ١٠ دقايق', '٣٠ من ٣٥ بالوقت', 'doing'),
    ('religion', 'صفحتين قرآن بعد الفجر', 'المصحف جنب السرير', '١٤ صفحة بالأسبوع', 'done'),
    ('health', 'نوم قبل ١٢ خمس ليالي', 'الشاشات تطفي ١١', '٥ من ٧', 'doing'),
    ('health', 'جيم ٣ مرات', 'أحد، ثلاثاء، خميس', '٣ حصص', 'todo'),
    ('money', 'سجّل كل مصروف', 'بنفس اللحظة من التطبيق', 'ولا يوم فاضي', 'done'),
    ('discipline', '٤ جلسات تركيز يومياً', '٥٠ دقيقة + ١٠ راحة', '٢٠ جلسة', 'doing'),
    ('business', 'ابعت ٣ عروض لعملاء', 'من قائمة الأسبوع الماضي', '٣ عروض مبعوتة', 'todo'),
    ('english', '٢٠ دقيقة استماع يومياً', 'بودكاست بالمواصلات', '١٤٠ دقيقة', 'doing'),
    ('content', 'بوست واحد عن مشروع', 'سكرينشوت + ٣ أسطر', 'منشور', 'todo'),
  ];

  Future<void> _seedPlan(DateTime weekStart) async {
    final items = <String, Map<String, dynamic>>{};
    final progress = <String, Map<String, dynamic>>{};
    for (final (i, it) in _items.indexed) {
      final id = 'demo-item-$i';
      items[id] = RoadmapItem(
        id: id,
        areaId: it.$1,
        kind: RoadmapKind.week,
        period: demoWeek,
        title: it.$2,
        how: it.$3,
        doneCriteria: it.$4,
        sort: i,
      ).toJson();
      if (it.$5 != 'todo') progress[id] = {'status': it.$5};
    }
    await _store.putAll('roadmap', items);
    await _store.putAll('progress', progress);

    final created = _now().toUtc();
    final tasks = [
      ('جهّز فاتورة العميل', 'money', true, TaskSource.user),
      ('اتصل بأبو أحمد بخصوص المشروع', 'business', false, TaskSource.user),
      ('راجع خطة الأسبوع الجاي', null, false, TaskSource.claude),
      ('حدّث الـ README بسكرينشوتات', 'content', true, TaskSource.user),
      ('احجز موعد الدكتور', 'health', false, TaskSource.user),
    ];
    await _store.putAll('tasks', {
      for (final (i, t) in tasks.indexed)
        'demo-task-$i': Task(
          id: 'demo-task-$i',
          userId: _uid,
          areaId: t.$2,
          weekStart: weekStart,
          title: t.$1,
          done: t.$3,
          doneAt: t.$3 ? created : null,
          source: t.$4,
          createdAt: created,
        ).toJson(),
    });

    final lastWeek = Dates.addDays(weekStart, -7);
    await _store.put(
      'reviews',
      Dates.key(lastWeek),
      WeeklyReview(
        userId: _uid,
        weekStart: lastWeek,
        summary: 'أسبوع منيح: الصلوات ثابتة والنوم تحسّن.',
        wins: 'ثلاث حصص جيم، وما فات ولا فجر.',
        nextFocus: 'العروض للعملاء قبل الخميس.',
      ).toJson(),
    );
  }

  // ------------------------------------------------------------------ days

  Future<void> _seedDays(DateTime today) async {
    final days = <String, Map<String, dynamic>>{};
    for (var back = historyDays; back >= 1; back--) {
      final date = Dates.addDays(today, -back);
      days[Dates.key(date)] = _day(date, back).toJson();
    }
    // Today: a morning in progress (Fajr + Dhuhr, a couple of pages).
    days[Dates.key(today)] = DayLog(
      userId: _uid,
      date: today,
      fajr: true,
      dhuhr: true,
      quranPages: 2,
      wakeAt: '05:40:00',
      focusSessions: 1,
      englishChecks: const ['shadowing'],
      mainTask: 'أخلّص شاشة الفواتير',
    ).toJson();
    await _store.putAll('days', days);
  }

  /// Fictional "main task of the day" lines (Tomorrow card, B7).
  static const _mainTasks = [
    'ابعت عرض لعميل جديد',
    'خلّص شاشة الإحصائيات',
    'سجّل فيديو قصير عن المشروع',
    'راجع مصاريف الأسبوع',
    'حضّر مكالمة العميل',
    'اكتب بوست عن التطبيق',
    'صلّح مشكلة تسجيل الدخول',
  ];

  DayLog _day(DateTime date, int back) {
    bool kept(double p) => _rnd.nextDouble() < p;
    final prayers = [kept(.85), kept(.95), kept(.9), kept(.97), kept(.9)];
    final late = <String>[if (prayers[0] && kept(.2)) 'fajr', if (prayers[2] && kept(.15)) 'asr'];
    final sleepH = 23 + _rnd.nextInt(2); // 23:xx or 00:xx
    final sleepM = _rnd.nextInt(6) * 10;
    final wakeM = 20 + _rnd.nextInt(5) * 10;
    final mainTask = _rndExtra.nextDouble() < .85
        ? _mainTasks[_rndExtra.nextInt(_mainTasks.length)]
        : null;
    String t(int h, int m) =>
        '${(h % 24).toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:00';
    return DayLog(
      userId: _uid,
      date: date,
      fajr: prayers[0],
      dhuhr: prayers[1],
      asr: prayers[2],
      maghrib: prayers[3],
      isha: prayers[4],
      latePrayers: DayLog.normalizeLate(late),
      quranPages: kept(.8) ? 1 + _rnd.nextInt(5) : 0,
      gym:
          const {DateTime.sunday, DateTime.tuesday, DateTime.thursday}.contains(date.weekday) &&
          kept(.8),
      sleepAt: t(sleepH, sleepM),
      wakeAt: t(5, wakeM),
      focusSessions: _rnd.nextInt(5),
      englishMinutes: kept(.7) ? 10 + _rnd.nextInt(3) * 10 : 0,
    ).copyWith(
      // The newer columns, from their own random stream (see _rndExtra).
      // English checks only since phase 2 (week 5), when English starts.
      englishChecks: back > 13
          ? const []
          : [
              for (final (id, p) in const [('shadowing', .6), ('roleplay', .35), ('writing', .3)])
                if (_rndExtra.nextDouble() < p) id,
            ],
      mainTask: mainTask,
      mainTaskDone: mainTask != null && _rndExtra.nextDouble() < .7,
      energy: _rndExtra.nextDouble() < .75 ? 2 + _rndExtra.nextInt(4) : null,
    );
  }

  // ----------------------------------------------------------------- money

  static const _spend = [
    (ExpenseCategory.food, 120.0, 'غدا'),
    (ExpenseCategory.coffee, 45.0, null),
    (ExpenseCategory.transport, 60.0, 'أوبر'),
    (ExpenseCategory.food, 85.0, null),
    (ExpenseCategory.outing, 300.0, 'عشا مع الشباب'),
    (ExpenseCategory.wife, 450.0, null),
    (ExpenseCategory.transport, 25.0, 'مترو'),
    (ExpenseCategory.tools, 15.0, null),
  ];

  Future<void> _seedMoney(DateTime today) async {
    final created = _now().toUtc();
    final expenses = <String, Map<String, dynamic>>{};
    var n = 0;
    for (var back = 30; back >= 0; back--) {
      final date = Dates.addDays(today, -back);
      final count = back == 0 ? 2 : 1 + _rnd.nextInt(3);
      for (var k = 0; k < count; k++) {
        final s = _spend[_rnd.nextInt(_spend.length)];
        final id = 'demo-expense-${n++}';
        expenses[id] = Expense(
          id: id,
          userId: _uid,
          date: date,
          createdAt: created,
          amount: (s.$2 * (0.8 + _rnd.nextDouble() * 0.4)).roundToDouble(),
          category: s.$1,
          note: s.$3,
        ).toJson();
      }
    }
    // Monthly subscription, in dollars.
    expenses['demo-expense-sub'] = Expense(
      id: 'demo-expense-sub',
      userId: _uid,
      date: Dates.addDays(today, -DemoFeatureSeeder.subscriptionDaysAgo),
      createdAt: created,
      amount: 20,
      currency: Currency.usd,
      category: ExpenseCategory.subs,
      note: 'اشتراك',
    ).toJson();
    await _store.putAll('expenses', expenses);

    await _store.putAll('income', {
      'demo-income-0': Income(
        id: 'demo-income-0',
        userId: _uid,
        date: Dates.addDays(today, -20),
        createdAt: created,
        amount: 600,
        source: IncomeSource.ownClient,
        note: 'تطبيق متجر',
      ).toJson(),
      'demo-income-1': Income(
        id: 'demo-income-1',
        userId: _uid,
        date: Dates.addDays(today, -4),
        createdAt: created,
        amount: 250,
        source: IncomeSource.hourly,
      ).toJson(),
    });
  }
}
