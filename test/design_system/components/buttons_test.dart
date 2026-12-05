import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/design_system/design_system.dart';

import '../harness.dart';

void main() {
  group('DsButton', () {
    testWidgets('taps, exposes an Arabic button label, >= 48dp', (t) async {
      var taps = 0;
      await pumpDs(t, DsButton(label: 'سجّل', onPressed: () => taps++));
      await t.tap(find.text('سجّل'));
      expect(taps, 1);
      expect(
        t.getSemantics(find.byType(DsButton)),
        isSemantics(
          label: 'سجّل',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(t.getSize(find.byType(DsButton)).height, greaterThanOrEqualTo(48));
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));
    });

    testWidgets('large is 56dp', (t) async {
      await pumpDs(
        t,
        DsButton(label: 'صلّيت', onPressed: () {}, size: DsButtonSize.large),
      );
      expect(t.getSize(find.byType(DsButton)).height, 56);
    });

    testWidgets('disabled and loading ignore taps', (t) async {
      var taps = 0;
      await pumpDs(
        t,
        Column(
          children: [
            const DsButton(label: 'معطّل', onPressed: null),
            DsButton(label: 'حفظ', onPressed: () => taps++, loading: true),
          ],
        ),
      );
      await t.tap(find.text('معطّل'), warnIfMissed: false);
      await t.tap(find.byType(DsButton).last, warnIfMissed: false);
      expect(taps, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final sem = t.getSemantics(find.byType(DsButton).last);
      expect(sem.value, 'لحظة…');
    });

    testWidgets('every variant renders in dark mode', (t) async {
      await pumpDs(
        t,
        Wrap(
          children: [
            for (final v in DsButtonVariant.values)
              DsButton(label: v.name, onPressed: () {}, variant: v),
          ],
        ),
        dark: true,
      );
      expect(find.byType(DsButton), findsNWidgets(4));
    });

    testWidgets('long label wraps at 200% text without overflow', (t) async {
      await pumpDs(
        t,
        DsButton(
          label: 'سجّل كل الصلوات اللي فاتتك اليوم مرة وحدة',
          icon: DsIcons.check,
          onPressed: () {},
          expand: true,
        ),
        textScale: 2,
        size: const Size(360, 800),
      );
      expect(t.takeException(), isNull);
    });
  });

  group('DsIconButton', () {
    testWidgets('label + tooltip, 48dp target even when drawn smaller', (
      t,
    ) async {
      var taps = 0;
      await pumpDs(
        t,
        DsIconButton(
          icon: DsIcons.gear,
          semanticLabel: 'الإعدادات',
          size: 32,
          onPressed: () => taps++,
        ),
      );
      expect(t.getSize(find.byType(DsIconButton)), const Size(48, 48));
      await t.tap(find.byType(DsIconButton));
      expect(taps, 1);
      expect(find.bySemanticsLabel('الإعدادات'), findsOneWidget);
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    });
  });

  group('DsIcon', () {
    testWidgets('only directional icons mirror in RTL', (t) async {
      await pumpDs(
        t,
        const Row(
          children: [DsIcon(DsIcons.check), DsIcon(DsIcons.caretRight)],
        ),
      );
      final icons = t.widgetList<Icon>(find.byType(Icon)).toList();
      expect(icons.first.icon!.matchTextDirection, isFalse);
      expect(icons.last.icon!.matchTextDirection, isTrue);
      expect(DsIcons.clock.matchTextDirection, isFalse);
      expect(DsIcons.arrowCounterClockwise.matchTextDirection, isTrue);
    });
  });
}
