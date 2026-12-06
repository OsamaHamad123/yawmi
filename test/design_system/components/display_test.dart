import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/widgets/state_views.dart';
import 'package:yawmi/core/widgets/yawmi_mark.dart';

import '../harness.dart';

const _names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
const _times = ['٥:٠٤', '١١:٤٧', '٢:٣٦', '٤:٥٥', '٦:١٧'];

List<DsPrayerItem> _items() => [
  for (var i = 0; i < 5; i++)
    DsPrayerItem(name: _names[i], time: _times[i], state: DsPrayerState.values[i]),
];

void main() {
  group('DsPrayerChip / DsPrayerStrip', () {
    testWidgets('each state has its Arabic TalkBack sentence', (t) async {
      await pumpDs(t, DsPrayerStrip(items: _items(), onTap: (_) {}));
      expect(
        t.getSemantics(find.byType(DsPrayerChip).first).label,
        'صلاة الفجر، الساعة ٥:٠٤، لسا ما دخل وقتها',
      );
      expect(
        t.getSemantics(find.byType(DsPrayerChip).at(1)),
        matchesSemantics(
          label: 'صلاة الظهر، الساعة ١١:٤٧، دخل وقتها، مش مسجّلة',
          hint: 'اضغط مرتين للتسجيل',
          isButton: true,
          hasToggledState: true,
          hasTapAction: true,
        ),
      );
      expect(
        t.getSemantics(find.byType(DsPrayerChip).at(3)),
        isSemantics(
          label: 'صلاة المغرب، الساعة ٤:٥٥، مسجّلة بوقتها',
          hint: 'اضغط مرتين لإلغاء التسجيل',
          isToggled: true,
        ),
      );
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('Fajr is at the start (rightmost in RTL); 56×72 minimum', (t) async {
      await pumpDs(t, DsPrayerStrip(items: _items()));
      final fajr = t.getCenter(find.text('الفجر'));
      final isha = t.getCenter(find.text('العشاء'));
      expect(fajr.dx, greaterThan(isha.dx));
      final size = t.getSize(find.byType(DsPrayerChip).first);
      expect(size.height, greaterThanOrEqualTo(72));
      expect(size.width, greaterThanOrEqualTo(56));
    });

    testWidgets('tap logs with a light impact and reports the index', (t) async {
      final haptics = recordHaptics(t);
      int? tapped;
      await pumpDs(t, DsPrayerStrip(items: _items(), onTap: (i) => tapped = i));
      await t.tap(find.text('العصر'));
      expect(tapped, 2);
      expect(haptics, ['HapticFeedbackType.lightImpact']);
    });

    testWidgets('done uses the prayerDone fill; next the accent border', (t) async {
      await pumpDs(t, DsPrayerStrip(items: _items()));
      BoxDecoration deco(int i) =>
          t
                  .widget<AnimatedContainer>(
                    find.descendant(
                      of: find.byType(DsPrayerChip).at(i),
                      matching: find.byType(AnimatedContainer),
                    ),
                  )
                  .decoration!
              as BoxDecoration;
      const c = YawmiColors.light;
      expect(deco(3).color, c.prayerDone);
      expect((deco(1).border! as Border).top.color, c.prayerNext);
      expect((deco(1).border! as Border).top.width, 2);
    });

    testWidgets('wraps into 3 + 2 rows above 160% text, no overflow', (t) async {
      await pumpDs(t, DsPrayerStrip(items: _items()), textScale: 2, size: const Size(360, 800));
      expect(t.takeException(), isNull);
      final fajr = t.getRect(find.byType(DsPrayerChip).first);
      final maghrib = t.getRect(find.byType(DsPrayerChip).at(3));
      expect(maghrib.top, greaterThan(fajr.bottom));
    });

    testWidgets('becoming done pulses, but not with reduced motion', (t) async {
      Widget chip(DsPrayerState s) => DsPrayerChip(name: 'الفجر', time: '٥:٠٤', state: s);
      await pumpDs(t, chip(DsPrayerState.next));
      await pumpDs(t, chip(DsPrayerState.doneOnTime));
      await t.pump(const Duration(milliseconds: 100));
      final scale = t.widget<ScaleTransition>(
        find.descendant(of: find.byType(DsPrayerChip), matching: find.byType(ScaleTransition)),
      );
      expect(scale.scale.value, greaterThan(1));
      await t.pumpAndSettle();

      await pumpDs(t, chip(DsPrayerState.next), disableAnimations: true);
      await pumpDs(t, chip(DsPrayerState.doneOnTime), disableAnimations: true);
      await t.pump(const Duration(milliseconds: 100));
      final still = t.widget<ScaleTransition>(
        find.descendant(of: find.byType(DsPrayerChip), matching: find.byType(ScaleTransition)),
      );
      expect(still.scale.value, 1);
    });
  });

  group('DsHabitTile', () {
    testWidgets('tap, long-press, custom actions, >= 96dp', (t) async {
      var taps = 0;
      var long = 0;
      await pumpDs(
        t,
        SizedBox(
          width: 120,
          child: DsHabitTile(
            icon: DsIcons.bookOpen,
            title: 'قرآن',
            value: '٢',
            onTap: () => taps++,
            onLongPress: () => long++,
            semanticActions: {'نقّص': () {}},
          ),
        ),
      );
      expect(t.getSize(find.byType(DsHabitTile)).height, greaterThanOrEqualTo(96));
      await t.tap(find.text('قرآن'));
      await t.longPress(find.text('قرآن'));
      expect(taps, 1);
      expect(long, 1);
      expect(
        t.getSemantics(find.byType(DsHabitTile)),
        isSemantics(label: 'قرآن، ٢', isButton: true, hasTapAction: true),
      );
    });
  });

  group('DsHabitTile three states', () {
    Future<void> pump(WidgetTester t, {double? progress, bool done = false}) => pumpDs(
      t,
      SizedBox(
        width: 120,
        child: DsHabitTile(
          icon: DsIcons.bookOpen,
          title: 'قرآن',
          value: '٢',
          progress: progress,
          done: done,
          onTap: () {},
        ),
      ),
    );
    final bar = find.byKey(const ValueKey('ds-habit-tile-partial'));
    void expectToggled(WidgetTester t, {required bool on}) =>
        expect(t.getSemantics(find.byType(DsHabitTile)), isSemantics(isToggled: on));

    testWidgets('empty: no bar, not done', (t) async {
      await pump(t, progress: 0);
      expect(bar, findsNothing);
      expectToggled(t, on: false);
    });

    testWidgets('partial: a bar, not done', (t) async {
      await pump(t, progress: 0.4);
      expect(bar, findsOneWidget);
      expectToggled(t, on: false);
    });

    testWidgets('goal met (progress >= 1 or done): filled, no bar', (t) async {
      await pump(t, progress: 1.2);
      expect(bar, findsNothing);
      expectToggled(t, on: true);
      await pump(t, done: true);
      expectToggled(t, on: true);
    });
  });

  group('DsNowCard', () {
    testWidgets('one action, light-impact haptic', (t) async {
      final haptics = recordHaptics(t);
      var acted = 0;
      await pumpDs(
        t,
        DsNowCard(
          title: 'الظهر أذّن من ١٢ د',
          subtitle: 'العصر بعد ٢:٤٨',
          actionLabel: 'صلّيت الظهر',
          onAction: () => acted++,
        ),
      );
      expect(find.byType(DsButton), findsOneWidget);
      await t.tap(find.text('صلّيت الظهر'));
      expect(acted, 1);
      expect(haptics, ['HapticFeedbackType.lightImpact']);
    });
  });

  group('DsProgressRing / DsProgressBar', () {
    testWidgets('percent semantics in Arabic; bar fills from the right', (t) async {
      await pumpDs(
        t,
        const SizedBox(
          width: 200,
          child: Column(
            children: [
              DsProgressRing(value: 0.4, semanticLabel: 'الأسبوع'),
              DsProgressBar(value: 0.25, semanticLabel: 'المال'),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        t.getSemantics(find.byType(DsProgressRing)),
        matchesSemantics(label: 'الأسبوع', value: '٤٠٪'),
      );
      expect(t.getSemantics(find.byType(DsProgressBar)).value, '٢٥٪');
      final bar = t.getRect(find.byType(DsProgressBar));
      final fill = t.getRect(
        find.descendant(of: find.byType(DsProgressBar), matching: find.byType(DecoratedBox)),
      );
      expect(fill.right, closeTo(bar.right, 0.01));
      expect(fill.width, closeTo(50, 0.5));
    });

    testWidgets('clamps out-of-range values', (t) async {
      await pumpDs(t, const DsProgressRing(value: 1.7));
      expect(t.getSemantics(find.byType(DsProgressRing)).value, '١٠٠٪');
    });
  });

  group('states', () {
    testWidgets('empty: message + one action', (t) async {
      var added = 0;
      await pumpDs(
        t,
        DsEmptyState(
          message: 'ما صرفت شي اليوم',
          actionLabel: 'ضيف مصروف',
          onAction: () => added++,
        ),
      );
      await t.tap(find.text('ضيف مصروف'));
      expect(added, 1);
    });

    testWidgets('error: retry button with the default copy', (t) async {
      var retried = 0;
      await pumpDs(t, DsErrorState(onRetry: () => retried++));
      expect(find.text('ما قدرنا نجيب البيانات.'), findsOneWidget);
      await t.tap(find.text('جرّب كمان مرة'));
      expect(retried, 1);
    });

    testWidgets('offline banner is a live region with the pending count', (t) async {
      await pumpDs(t, const DsOfflineBanner(pendingCount: 3));
      expect(find.textContaining('٣ تسجيلات'), findsOneWidget);
      expect(t.getSemantics(find.byType(DsOfflineBanner)), isSemantics(isLiveRegion: true));
    });

    testWidgets('loading has an Arabic label', (t) async {
      await pumpDs(t, const DsLoading());
      expect(find.bySemanticsLabel('لحظة…'), findsOneWidget);
    });

    testWidgets('legacy shims render the new components', (t) async {
      await pumpDs(
        t,
        const Column(
          children: [
            SectionCard(title: 'قديم', child: Text('x')),
            EmptyView(message: 'فاضي', icon: Icons.insights),
            YawmiMark(size: 36, sunHeight: 0.7),
          ],
        ),
        size: const Size(400, 900),
      );
      expect(find.byType(DsCard), findsOneWidget);
      expect(find.byType(DsEmptyState), findsOneWidget);
      expect(find.byType(DaabMark), findsOneWidget);
    });
  });

  group('DaabMark', () {
    testWidgets('labelled "دأب" unless decorative', (t) async {
      await pumpDs(
        t,
        const Row(
          children: [
            DaabMark(),
            DaabMark(variant: DaabMarkVariant.tile, semanticLabel: null),
          ],
        ),
      );
      expect(find.bySemanticsLabel('دأب'), findsOneWidget);
      expect(t.getSize(find.byType(DaabMark).first), const Size(40, 40));
    });
  });

  group('DsHaptics', () {
    testWidgets('disabled setting silences everything', (t) async {
      final haptics = recordHaptics(t);
      DsHaptics.enabled = false;
      addTearDown(() => DsHaptics.enabled = true);
      DsHaptics.selection();
      DsHaptics.log();
      DsHaptics.longPress();
      expect(haptics, isEmpty);
    });

    testWidgets('success = medium then light 80ms later', (t) async {
      final haptics = recordHaptics(t);
      DsHaptics.success();
      await t.pump(const Duration(milliseconds: 100));
      expect(haptics, ['HapticFeedbackType.mediumImpact', 'HapticFeedbackType.lightImpact']);
    });
  });
}
