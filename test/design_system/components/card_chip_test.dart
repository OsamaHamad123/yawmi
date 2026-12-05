import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/design_system/design_system.dart';

import '../harness.dart';

void main() {
  group('DsCard / DsSectionTitle', () {
    testWidgets('title is a header, action is tappable', (t) async {
      var actions = 0;
      await pumpDs(
        t,
        DsCard(
          title: 'مهام اليوم',
          actionLabel: 'كلها',
          onAction: () => actions++,
          areaId: 'religion',
          child: const Text('محتوى'),
        ),
      );
      expect(find.text('محتوى'), findsOneWidget);
      expect(
        t.getSemantics(find.text('مهام اليوم')),
        isSemantics(label: 'مهام اليوم', isHeader: true),
      );
      await t.tap(find.text('كلها'));
      expect(actions, 1);
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('area stripe sits on the start edge (right in RTL)', (t) async {
      await pumpDs(
        t,
        const SizedBox(
          width: 300,
          child: DsCard(areaId: 'money', child: SizedBox(height: 40)),
        ),
      );
      final card = t.getRect(find.byType(DsCard));
      final stripe = t.getRect(
        find.descendant(
          of: find.byType(DsCard),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(stripe.right, card.right);
      expect(stripe.width, 4);
    });
  });

  group('DsChip', () {
    testWidgets('toggles with a selection haptic and exposes selected', (
      t,
    ) async {
      final haptics = recordHaptics(t);
      bool? got;
      await pumpDs(
        t,
        DsChip(
          label: 'أكل',
          icon: DsIcons.forkKnife,
          onSelected: (v) => got = v,
        ),
      );
      await t.tap(find.text('أكل'));
      expect(got, isTrue);
      expect(haptics, ['HapticFeedbackType.selectionClick']);
      expect(
        t.getSemantics(find.byType(DsChip)),
        isSemantics(
          label: 'أكل',
          isButton: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('selected without icon shows a check (not color only)', (
      t,
    ) async {
      await pumpDs(t, DsChip(label: 'خلص', selected: true, onSelected: (_) {}));
      final icon = t.widget<Icon>(find.byType(Icon));
      expect(icon.icon, DsIconsBold.check);
      expect(
        t.getSemantics(find.byType(DsChip)),
        isSemantics(isSelected: true),
      );
    });

    testWidgets('area variant shows a dot; large is 56dp', (t) async {
      await pumpDs(
        t,
        DsChip(
          label: 'الدين',
          areaId: 'religion',
          large: true,
          onSelected: (_) {},
        ),
      );
      expect(t.getSize(find.byType(DsChip)).height, 56);
    });

    testWidgets('disabled ignores onSelected but calls onDisabledTap', (
      t,
    ) async {
      var selected = 0;
      var explained = 0;
      await pumpDs(
        t,
        DsChip(
          label: 'أكل',
          enabled: false,
          onSelected: (_) => selected++,
          onDisabledTap: () => explained++,
        ),
      );
      await t.tap(find.text('أكل'));
      expect(selected, 0);
      expect(explained, 1);
    });
  });
}
