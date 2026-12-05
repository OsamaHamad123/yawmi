import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/design_system/design_system.dart';

import '../harness.dart';

String _type(String keys, {bool decimal = true}) {
  var v = '';
  for (final k in keys.split('')) {
    v = DsNumericKeypad.apply(
      v,
      k == '<' ? DsNumericKeypad.backspaceKey : k,
      allowDecimal: decimal,
    );
  }
  return v;
}

class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  String v = '';

  @override
  Widget build(BuildContext context) => Column(
    children: [
      DsAmountDisplay(value: v, unit: 'ج.م'),
      DsNumericKeypad(value: v, onChanged: (n) => setState(() => v = n)),
    ],
  );
}

void main() {
  group('DsNumericKeypad.apply', () {
    test('digits, decimal, backspace', () {
      expect(_type('120'), '120');
      expect(_type('12.5'), '12.5');
      expect(_type('.5'), '0.5');
      expect(_type('1..2'), '1.2');
      expect(_type('1.234'), '1.23'); // max 2 decimals
      expect(_type('007'), '7'); // no leading zeros
      expect(_type('12<'), '1');
      expect(_type('<'), '');
      expect(_type('1.5', decimal: false), '15');
      expect(_type('123456789'), '1234567'); // max 7 integer digits
    });
  });

  group('DsAmountDisplay.format', () {
    test('Arabic digits and ٫', () {
      expect(DsAmountDisplay.format('120.5'), '١٢٠٫٥');
      expect(DsAmountDisplay.format('12.'), '١٢٫');
    });
  });

  testWidgets('typing on the keypad updates the amount + live region', (
    t,
  ) async {
    final haptics = recordHaptics(t);
    await pumpDs(t, const _Host());
    for (final k in ['١', '٢', '٠']) {
      await t.tap(find.text(k));
      await t.pump();
    }
    final amount = t.getSemantics(find.byType(DsAmountDisplay));
    expect(amount.label, 'المبلغ ١٢٠ ج.م');
    expect(amount, isSemantics(isLiveRegion: true));
    await t.tap(find.bySemanticsLabel('امسح'));
    await t.pump();
    expect(t.getSemantics(find.byType(DsAmountDisplay)).label, 'المبلغ ١٢ ج.م');
    await t.longPress(find.bySemanticsLabel('امسح'));
    await t.pump();
    expect(t.getSemantics(find.byType(DsAmountDisplay)).label, 'المبلغ ٠ ج.م');
    expect(haptics.first, 'HapticFeedbackType.selectionClick');
  });

  testWidgets('RTL layout: ١ top-right, ٫ bottom-right, ⌫ bottom-left; '
      'keys are 64dp', (t) async {
    await pumpDs(t, DsNumericKeypad(value: '', onChanged: (_) {}));
    final one = t.getCenter(find.text('١'));
    final three = t.getCenter(find.text('٣'));
    final dot = t.getCenter(find.text('٫'));
    final back = t.getCenter(find.bySemanticsLabel('امسح'));
    expect(one.dx, greaterThan(three.dx));
    expect(dot.dx, greaterThan(back.dx));
    expect(one.dy, lessThan(dot.dy));
    expect(
      t
          .getSize(
            find.ancestor(of: find.text('٥'), matching: find.byType(InkWell)),
          )
          .height,
      greaterThanOrEqualTo(64),
    );
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
  });
}
