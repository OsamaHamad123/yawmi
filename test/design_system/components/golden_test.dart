// Golden baselines for the key components, light + dark, RTL.
// Regenerate: flutter test test/design_system --update-goldens
// Text uses the test font (boxes) on purpose, but icon glyphs still
// anti-alias differently per OS (the 200% prayer strip differed by ~2% on
// Linux). Baselines are made on Windows, so CI (Linux) skips this tag:
// `flutter test --exclude-tags golden`.
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/design_system/design_system.dart';

import '../harness.dart';

const _key = ValueKey('golden');

Future<void> _golden(
  WidgetTester t,
  String name,
  Widget child, {
  Size size = const Size(400, 300),
  double textScale = 1,
}) async {
  for (final dark in [false, true]) {
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(dsApp(child, dark: dark, textScale: textScale, boundaryKey: _key));
    await t.pumpAndSettle();
    await expectLater(
      find.byKey(_key),
      matchesGoldenFile('goldens/$name.${dark ? 'dark' : 'light'}.png'),
    );
  }
}

const _names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
const _times = ['٥:٠٤', '١١:٤٧', '٢:٣٦', '٤:٥٥', '٦:١٧'];
const _states = [
  DsPrayerState.doneOnTime,
  DsPrayerState.doneLate,
  DsPrayerState.missed,
  DsPrayerState.next,
  DsPrayerState.upcoming,
];

Widget _strip() => DsPrayerStrip(
  items: [
    for (var i = 0; i < 5; i++) DsPrayerItem(name: _names[i], time: _times[i], state: _states[i]),
  ],
  onTap: (_) {},
);

void main() {
  testWidgets('buttons', (t) async {
    void noop() {}
    await _golden(
      t,
      'buttons',
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          DsButton(label: 'سجّل', onPressed: noop, icon: DsIcons.check),
          DsButton(label: 'إلغاء', onPressed: noop, variant: DsButtonVariant.secondary),
          DsButton(label: 'كلها', onPressed: noop, variant: DsButtonVariant.ghost),
          DsButton(label: 'امسح', onPressed: noop, variant: DsButtonVariant.danger),
          const DsButton(label: 'معطّل', onPressed: null),
          DsButton(label: 'صلّيت', onPressed: noop, size: DsButtonSize.large, expand: true),
          DsIconButton(
            icon: DsIconsBold.plus,
            semanticLabel: 'ضيف',
            onPressed: noop,
            variant: DsIconButtonVariant.filled,
          ),
          DsIconButton(
            icon: DsIcons.x,
            semanticLabel: 'سكّر',
            onPressed: noop,
            variant: DsIconButtonVariant.tonal,
          ),
        ],
      ),
    );
  });

  testWidgets('prayer strip', (t) async {
    await _golden(t, 'prayer_strip', _strip(), size: const Size(400, 200));
  });

  testWidgets('prayer strip at 200% text', (t) async {
    await _golden(t, 'prayer_strip_2x', _strip(), size: const Size(360, 420), textScale: 2);
  });

  testWidgets('stepper + toggle + chips', (t) async {
    await _golden(
      t,
      'inputs',
      Column(
        children: [
          DsStepper(value: 12, label: 'القرآن', unit: 'صفحات', onChanged: (_) {}),
          DsToggleTile(title: 'تذكير', value: true, onChanged: (_) {}),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              DsChip(label: 'أكل', icon: DsIcons.forkKnife, selected: true, onSelected: (_) {}),
              DsChip(label: 'قهوة', onSelected: (_) {}),
              DsChip(label: 'الدين', areaId: 'religion', selected: true, onSelected: (_) {}),
              const DsChip(label: 'معطّل', enabled: false),
            ],
          ),
        ],
      ),
      size: const Size(400, 340),
    );
  });

  testWidgets('keypad sheet', (t) async {
    await _golden(
      t,
      'keypad_sheet',
      DsSheetFrame(
        title: 'مصروف',
        child: Column(
          children: [
            const DsAmountDisplay(value: '120.5', unit: 'ج.م'),
            DsNumericKeypad(value: '120.5', onChanged: (_) {}),
          ],
        ),
      ),
      size: const Size(400, 520),
    );
  });

  testWidgets('cards, rows, progress, now card', (t) async {
    await _golden(
      t,
      'cards',
      Column(
        children: [
          DsNowCard(
            title: 'الظهر أذّن من ١٢ د',
            subtitle: 'العصر بعد ٢:٤٨',
            actionLabel: 'صلّيت الظهر',
            onAction: () {},
          ),
          const SizedBox(height: 12),
          DsCard(
            title: 'مصاريف اليوم',
            areaId: 'money',
            padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
            child: Column(
              children: [
                DsListRow(
                  title: 'أكل',
                  subtitle: '١:١٠ م',
                  leadingIcon: DsIcons.forkKnife,
                  trailingText: '٨٥ ج.م',
                  onTap: () {},
                ),
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      DsProgressRing(value: 0.6, child: Text('٣/٥')),
                      SizedBox(width: 16),
                      Expanded(child: DsProgressBar(value: 0.35)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      size: const Size(400, 460),
    );
  });

  testWidgets('habit tiles: empty, partial, goal met, text value', (t) async {
    Widget tile(String value, {double? progress, bool done = false, bool text = false}) => Expanded(
      child: DsHabitTile(
        icon: DsIcons.bookOpen,
        activeIcon: DsIconsFill.bookOpen,
        title: 'القرآن',
        value: value,
        caption: 'من ٥ صفحات',
        progress: progress,
        done: done,
        textValue: text,
        onTap: () {},
      ),
    );
    await _golden(
      t,
      'habit_tiles',
      Column(
        children: [
          Row(
            children: [
              tile('٠', progress: 0),
              const SizedBox(width: 8),
              tile('٢', progress: 0.4),
              const SizedBox(width: 8),
              tile('٥', progress: 1),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              tile('مش يومه', text: true),
              const SizedBox(width: 8),
              tile('رحت ✓', done: true, text: true),
              const Spacer(),
            ],
          ),
        ],
      ),
      size: const Size(400, 400),
    );
  });

  testWidgets('states + mark', (t) async {
    await _golden(
      t,
      'states',
      Column(
        children: [
          const DsOfflineBanner(),
          Row(
            children: [
              Expanded(
                child: DsEmptyState(
                  message: 'ما صرفت شي اليوم',
                  icon: DsIconsDuotone.wallet,
                  actionLabel: 'ضيف',
                  onAction: () {},
                  compact: true,
                ),
              ),
              Expanded(child: DsErrorState(onRetry: () {}, compact: true)),
            ],
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              DaabMark(size: 72, variant: DaabMarkVariant.tile),
              DaabMark(size: 56),
              DaabMark(variant: DaabMarkVariant.mono),
            ],
          ),
        ],
      ),
      size: const Size(400, 520),
    );
  });
}
