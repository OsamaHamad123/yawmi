import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/design_system/design_system.dart';

import '../harness.dart';

class _StepperHost extends StatefulWidget {
  const _StepperHost({this.initial = 2, this.max});

  final int initial;
  final int? max;

  @override
  State<_StepperHost> createState() => _StepperHostState();
}

class _StepperHostState extends State<_StepperHost> {
  late int v = widget.initial;

  @override
  Widget build(BuildContext context) => DsStepper(
    value: v,
    label: 'القرآن',
    unit: 'صفحات',
    max: widget.max,
    onChanged: (n) => setState(() => v = n),
  );
}

Finder _btn(String label) => find.bySemanticsLabel(label);

void main() {
  group('DsStepper', () {
    testWidgets('+ / − change the value, shown in Arabic digits', (t) async {
      final haptics = recordHaptics(t);
      await pumpDs(t, const _StepperHost());
      expect(find.text('٢'), findsOneWidget);
      await t.tap(_btn('زيد القرآن'));
      await t.pumpAndSettle();
      expect(find.text('٣'), findsOneWidget);
      await t.tap(_btn('نقّص القرآن'));
      await t.pumpAndSettle();
      expect(find.text('٢'), findsOneWidget);
      expect(haptics, everyElement('HapticFeedbackType.selectionClick'));
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('+ is at the start (right) in RTL, − is not accent', (t) async {
      await pumpDs(t, const _StepperHost());
      final plus = t.getCenter(_btn('زيد القرآن'));
      final minus = t.getCenter(_btn('نقّص القرآن'));
      expect(plus.dx, greaterThan(minus.dx));
      final materials = t
          .widgetList<Material>(
            find.descendant(
              of: find.byType(DsStepper),
              matching: find.byType(Material),
            ),
          )
          .map((m) => m.color)
          .toList();
      const c = YawmiColors.light;
      expect(materials, contains(c.primary));
      expect(materials, contains(c.surface2));
      expect(materials, isNot(contains(c.accent)));
    });

    testWidgets('clamps at min and max; buttons disable', (t) async {
      await pumpDs(t, const _StepperHost(initial: 0, max: 1));
      await t.tap(_btn('نقّص القرآن'));
      await t.pumpAndSettle();
      expect(find.text('٠'), findsOneWidget);
      await t.tap(_btn('زيد القرآن'));
      await t.pumpAndSettle();
      await t.tap(_btn('زيد القرآن'));
      await t.pumpAndSettle();
      expect(find.text('١'), findsOneWidget);
    });

    testWidgets('adjustable semantics: value + increase action', (t) async {
      final handle = t.ensureSemantics();
      await pumpDs(t, const _StepperHost());
      final node = t.getSemantics(find.byType(DsStepper));
      expect(node.label, 'القرآن');
      expect(node.value, '٢ صفحات');
      expect(node.increasedValue, '٣ صفحات');
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await t.pumpAndSettle();
      expect(find.text('٣'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('long-press repeats with acceleration', (t) async {
      await pumpDs(t, const _StepperHost(initial: 0));
      final g = await t.startGesture(t.getCenter(_btn('زيد القرآن')));
      await t.pump(const Duration(milliseconds: 600)); // long-press fires
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 260));
      await t.pump(const Duration(milliseconds: 220));
      await g.up();
      await t.pumpAndSettle();
      final shown = t
          .widgetList<Text>(
            find.descendant(
              of: find.byType(DsStepper),
              matching: find.byType(Text),
            ),
          )
          .map((w) => w.data)
          .first;
      expect(shown, isNot('٠'));
    });

    testWidgets('fits at 200% text in a narrow card', (t) async {
      await pumpDs(
        t,
        const _StepperHost(initial: 604),
        textScale: 2,
        size: const Size(320, 600),
      );
      expect(t.takeException(), isNull);
    });
  });

  group('DsToggleTile', () {
    testWidgets('whole row toggles; merged toggle semantics', (t) async {
      var value = false;
      await pumpDs(
        t,
        StatefulBuilder(
          builder: (context, set) => DsToggleTile(
            title: 'تذكير الفجر',
            value: value,
            onChanged: (v) => set(() => value = v),
          ),
        ),
      );
      await t.tap(find.text('تذكير الفجر'));
      await t.pump();
      expect(value, isTrue);
      expect(
        t.getSemantics(find.byType(Switch)),
        isSemantics(label: 'تذكير الفجر', isToggled: true),
      );
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    });
  });

  group('DsListRow', () {
    testWidgets('swipe toward the start (right in RTL) deletes', (t) async {
      var deleted = 0;
      await pumpDs(
        t,
        DsListRow(
          title: 'أكل',
          trailingText: '٨٥ ج.م',
          deleteKey: const ValueKey('e1'),
          onDelete: () => deleted++,
        ),
      );
      // Wrong way first: nothing.
      await t.drag(find.text('أكل'), const Offset(-500, 0));
      await t.pumpAndSettle();
      expect(deleted, 0);
      await t.drag(find.text('أكل'), const Offset(500, 0));
      await t.pumpAndSettle();
      expect(deleted, 1);
    });

    testWidgets('delete is also a TalkBack custom action', (t) async {
      var deleted = 0;
      final handle = t.ensureSemantics();
      await pumpDs(
        t,
        DsListRow(
          title: 'أكل',
          subtitle: '١:١٠ م',
          deleteKey: const ValueKey('e1'),
          onDelete: () => deleted++,
          onTap: () {},
        ),
      );
      final node = t.getSemantics(find.text('أكل'));
      expect(node.label, contains('أكل'));
      expect(node.label, contains('١:١٠ م'));
      final owner = node.owner!;
      // Find the node that carries the custom action.
      SemanticsNode? withAction;
      void visit(SemanticsNode n) {
        final data = n.getSemanticsData();
        if (data.customSemanticsActionIds?.isNotEmpty ?? false) withAction = n;
        n.visitChildren((c) {
          visit(c);
          return true;
        });
      }

      visit(owner.rootSemanticsNode!);
      expect(withAction, isNotNull);
      final id = withAction!.getSemanticsData().customSemanticsActionIds!.first;
      owner.performAction(withAction!.id, SemanticsAction.customAction, id);
      await t.pump();
      expect(deleted, 1);
      handle.dispose();
    });

    testWidgets('undo snackbar shows "تراجع" and calls back', (t) async {
      var undone = 0;
      await pumpDs(
        t,
        Builder(
          builder: (context) => DsButton(
            label: 'احذف',
            onPressed: () => showDsUndoSnackBar(
              context,
              message: 'انحذف',
              onUndo: () => undone++,
            ),
          ),
        ),
      );
      await t.tap(find.text('احذف'));
      await t.pumpAndSettle();
      expect(find.text('انحذف'), findsOneWidget);
      await t.tap(find.text('تراجع'));
      await t.pumpAndSettle();
      expect(undone, 1);
    });
  });

  group('showDsSheet', () {
    testWidgets('opens with handle + title, RTL, and closes', (t) async {
      await pumpDs(
        t,
        Builder(
          builder: (context) => DsButton(
            label: 'افتح',
            onPressed: () => showDsSheet<void>(
              context: context,
              title: 'مصروف',
              builder: (_) => const Text('جوّا'),
            ),
          ),
        ),
      );
      await t.tap(find.text('افتح'));
      await t.pumpAndSettle();
      expect(find.byType(DsSheetFrame), findsOneWidget);
      expect(find.text('مصروف'), findsOneWidget);
      expect(
        Directionality.of(t.element(find.text('جوّا'))),
        TextDirection.rtl,
      );
      await t.tapAt(const Offset(200, 20)); // barrier
      await t.pumpAndSettle();
      expect(find.byType(DsSheetFrame), findsNothing);
    });

    testWidgets('scrolls instead of overflowing at 200% text', (t) async {
      await pumpDs(
        t,
        Builder(
          builder: (context) => DsButton(
            label: 'افتح',
            onPressed: () => showDsSheet<void>(
              context: context,
              title: 'مصروف',
              builder: (_) => DsNumericKeypad(value: '', onChanged: (_) {}),
            ),
          ),
        ),
        textScale: 2,
        size: const Size(360, 640),
      );
      await t.tap(find.text('افتح'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });
}
