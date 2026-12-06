import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/money/domain/expense_habits.dart';
import 'package:yawmi/features/money/domain/expense_quick_picks.dart';
import 'package:yawmi/features/money/domain/money_repository.dart';
import 'package:yawmi/features/money/presentation/expense_categories_cubit.dart';
import 'package:yawmi/features/money/presentation/widgets/expense_categories_settings.dart';
import 'package:yawmi/features/money/presentation/widgets/money_format.dart';
import 'package:yawmi/features/today/presentation/sheets/expense_sheet.dart';
import 'package:yawmi/features/today/presentation/widgets/today_format.dart';

class _MockMoney extends Mock implements MoneyRepository {}

class _MemPrefs implements ExpenseSheetPrefs {
  Currency? currency;
  CategoryPrefs cats = CategoryPrefs.none;

  @override
  Currency? lastCurrency() => currency;
  @override
  Future<void> setLastCurrency(Currency c) async => currency = c;
  @override
  CategoryPrefs categories() => cats;
  @override
  Future<void> setCategories(CategoryPrefs p) async => cats = p;
}

var _id = 0;
Expense _e(
  double amount,
  ExpenseCategory c, {
  required DateTime at,
  Currency currency = Currency.egp,
  bool work = false,
}) => Expense(
  id: 'e${_id++}',
  userId: 'u',
  date: DateTime(at.year, at.month, at.day),
  createdAt: at.toUtc(),
  amount: amount,
  currency: currency,
  category: c,
  isWork: work,
);

void main() {
  // Sunday 2026-12-06, 09:00.
  final now = DateTime(2026, 12, 6, 9);
  DateTime ago(int days, int hour) => DateTime(2026, 12, 6 - days, hour, 15);

  final recent = [
    _e(45, ExpenseCategory.coffee, at: ago(1, 8)),
    _e(45, ExpenseCategory.coffee, at: ago(2, 10)),
    _e(45, ExpenseCategory.coffee, at: ago(3, 9)),
    _e(20, ExpenseCategory.transport, at: ago(1, 7)),
    _e(20, ExpenseCategory.transport, at: ago(4, 11)),
    _e(5, ExpenseCategory.transport, at: ago(4, 11), currency: Currency.usd),
    _e(5, ExpenseCategory.transport, at: ago(5, 11), currency: Currency.usd),
    // Evening habit: not offered in the morning.
    _e(150, ExpenseCategory.food, at: ago(1, 20)),
    _e(150, ExpenseCategory.food, at: ago(2, 20)),
    _e(150, ExpenseCategory.food, at: ago(3, 21)),
    _e(150, ExpenseCategory.food, at: ago(4, 21)),
    // Once only: not a habit. Work: never.
    _e(300, ExpenseCategory.clothes, at: ago(1, 9)),
    _e(99, ExpenseCategory.tools, at: ago(1, 9), work: true),
    _e(99, ExpenseCategory.tools, at: ago(2, 9), work: true),
  ];

  group('ExpenseHabits', () {
    test('usuals: most frequent near this time of day, max 3', () {
      final u = ExpenseHabits.usuals(recent, now);
      expect(u, const [
        ExpenseUsual(amount: 45, currency: Currency.egp, category: ExpenseCategory.coffee),
        // Same count: the most recent first.
        ExpenseUsual(amount: 20, currency: Currency.egp, category: ExpenseCategory.transport),
        ExpenseUsual(amount: 5, currency: Currency.usd, category: ExpenseCategory.transport),
      ]);
      expect(
        ExpenseHabits.usuals(recent, DateTime(2026, 12, 6, 21)).first.category,
        ExpenseCategory.food,
      );
    });

    test('usuals wrap around midnight and skip hidden categories', () {
      final late = [
        _e(30, ExpenseCategory.coffee, at: ago(1, 23)),
        _e(30, ExpenseCategory.coffee, at: ago(2, 23)),
      ];
      expect(ExpenseHabits.usuals(late, DateTime(2026, 12, 6, 1)), hasLength(1));
      final hidden = const CategoryPrefs().setHidden(ExpenseCategory.coffee, hide: true);
      expect(ExpenseHabits.usuals(late, DateTime(2026, 12, 6, 1), prefs: hidden), isEmpty);
    });

    test('byUse: most used first, ties in enum order, "other" last', () {
      final order = ExpenseHabits.byUse(recent);
      expect(order.take(4), [
        ExpenseCategory.food,
        ExpenseCategory.transport,
        ExpenseCategory.coffee,
        ExpenseCategory.tools,
      ]);
      expect(order.last, ExpenseCategory.other);
      expect(order.toSet(), ExpenseCategory.values.toSet());

      final hidden = const CategoryPrefs()
          .setHidden(ExpenseCategory.wife, hide: true)
          .setHidden(ExpenseCategory.other, hide: true);
      final visible = ExpenseHabits.byUse(recent, prefs: hidden);
      expect(visible, isNot(contains(ExpenseCategory.wife)));
      expect(visible, contains(ExpenseCategory.other), reason: 'never hidden');
    });
  });

  group('CategoryPrefs', () {
    test('rename trims, caps, blank resets; json round-trips', () {
      var p = const CategoryPrefs().rename(ExpenseCategory.wife, '  البيت  ');
      expect(p.labelOf(ExpenseCategory.wife), 'البيت');
      p = p.rename(ExpenseCategory.food, 'x' * 40);
      expect(p.labelOf(ExpenseCategory.food), hasLength(CategoryPrefs.maxLabelLength));
      p = p.setHidden(ExpenseCategory.outing, hide: true);
      expect(CategoryPrefs.fromJson(p.toJson()), p);
      expect(p.rename(ExpenseCategory.wife, ' ').labelOf(ExpenseCategory.wife), isNull);
      expect(
        CategoryPrefs.fromJson({
          'labels': {'nope': 'x', 'food': 3},
          'hidden': ['other', 'coffee', 7],
        }),
        const CategoryPrefs(hidden: {ExpenseCategory.coffee}),
      );
    });
  });

  group('ExpenseQuickPicks', () {
    test('reads the last 30 days and the remembered currency', () async {
      final money = _MockMoney();
      final prefs = _MemPrefs()..currency = Currency.usd;
      when(() => money.cachedExpenses(any(), any())).thenReturn(recent);
      final picks = ExpenseQuickPicks(money, prefs, clock: () => now);
      final setup = picks.setup();
      expect(setup.currency, Currency.usd);
      expect(setup.usuals, hasLength(3));
      verify(() => money.cachedExpenses(DateTime(2026, 11, 7), DateTime(2026, 12, 6))).called(1);
      await picks.rememberCurrency(Currency.egp);
      expect(prefs.currency, Currency.egp);
    });
  });

  group('expense sheet', () {
    late _MockMoney money;
    late _MemPrefs prefs;

    setUp(() {
      money = _MockMoney();
      prefs = _MemPrefs();
      when(() => money.cachedExpenses(any(), any())).thenReturn(recent);
    });

    Future<List<ExpenseDraft>> pump(WidgetTester tester) async {
      final saved = <ExpenseDraft>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: ExpenseSheet(
                  picks: ExpenseQuickPicks(money, prefs, clock: () => now),
                  onSave: (d) async {
                    saved.add(d);
                    return _e(d.amount, d.category, at: now, currency: d.currency);
                  },
                ),
              ),
            ),
          ),
        ),
      );
      return saved;
    }

    testWidgets('a usual button saves in one tap and remembers the currency', (tester) async {
      final saved = await pump(tester);
      expect(find.text(MoneyStrings.usualTitle), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('usual-2')));
      await tester.pumpAndSettle();
      expect(saved.single.amount, 5);
      expect(saved.single.currency, Currency.usd);
      expect(saved.single.category, ExpenseCategory.transport);
      expect(prefs.currency, Currency.usd);
    });

    testWidgets('categories by use, custom labels, hidden left out', (tester) async {
      prefs
        ..currency = Currency.usd
        ..cats = const CategoryPrefs()
            .rename(ExpenseCategory.food, 'فطور')
            .setHidden(ExpenseCategory.wife, hide: true);
      await pump(tester);
      expect(find.text('فطور'), findsOneWidget);
      expect(find.byKey(const ValueKey('category-wife')), findsNothing);
      final food = tester.getCenter(find.byKey(const ValueKey('category-food')));
      final subs = tester.getCenter(find.byKey(const ValueKey('category-subs')));
      expect(food.dy < subs.dy || (food.dy == subs.dy && food.dx > subs.dx), isTrue);
      // The remembered currency is preselected.
      final usd = tester.widget<DsChip>(find.byKey(const ValueKey('currency-usd')));
      expect(usd.selected, isTrue);
    });

    testWidgets('without the money feature: plain sheet', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(child: ExpenseSheet(onSave: (_) async => null)),
          ),
        ),
      );
      expect(find.text(MoneyStrings.usualTitle), findsNothing);
      expect(find.text(TodayFormat.category(ExpenseCategory.wife)), findsOneWidget);
    });
  });

  group('category settings', () {
    tearDown(() => MoneyFormat.labels = CategoryPrefs.none);

    testWidgets('rename and hide from the settings sheet', (tester) async {
      final prefs = _MemPrefs();
      final cubit = ExpenseCategoriesCubit(prefs);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: ExpenseCategoriesSettingsRow(cubit: cubit)),
          ),
        ),
      );
      expect(find.text(MoneyStrings.categoriesSummary(0)), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('expense-categories-settings')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('category-visible-outing')));
      await tester.pumpAndSettle();
      expect(prefs.cats.isHidden(ExpenseCategory.outing), isTrue);
      expect(find.byKey(const ValueKey('category-visible-other')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('category-row-wife')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('category-name-field')), 'البيت');
      await tester.tap(find.text(MoneyStrings.saveName));
      await tester.pumpAndSettle();
      expect(prefs.cats.labelOf(ExpenseCategory.wife), 'البيت');
      expect(MoneyFormat.category(ExpenseCategory.wife), 'البيت');
      expect(find.text('البيت'), findsOneWidget);
      await cubit.close();
    });
  });
}
