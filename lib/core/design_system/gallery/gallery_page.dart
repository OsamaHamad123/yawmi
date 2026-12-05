import 'package:flutter/material.dart';

import '../../l10n/digits.dart';
import '../../theme/app_theme.dart';
import '../design_system.dart';

/// Debug gallery of every design-system component, in light or dark.
/// Not routed yet (WS-H adds `/_gallery`). Copy here is sample data only,
/// so it stays inline instead of going to l10n.
class GalleryPage extends StatefulWidget {
  const GalleryPage({
    super.key,
    this.googleFonts = true,
    this.initialDark = false,
  });

  /// False in tests (no network font loading).
  final bool googleFonts;
  final bool initialDark;

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  late bool _dark = widget.initialDark;

  @override
  Widget build(BuildContext context) {
    final theme = _dark
        ? AppTheme.dark(googleFonts: widget.googleFonts)
        : AppTheme.light(googleFonts: widget.googleFonts);
    return Theme(
      data: theme,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(
              title: const Text('مكوّنات دأب'),
              actions: [
                DsIconButton(
                  icon: _dark ? DsIcons.sun : DsIcons.moon,
                  semanticLabel: _dark ? 'الوضع الفاتح' : 'الوضع الغامق',
                  onPressed: () => setState(() => _dark = !_dark),
                ),
              ],
            ),
            body: const _GalleryBody(),
          ),
        ),
      ),
    );
  }
}

class _GalleryBody extends StatelessWidget {
  const _GalleryBody();

  @override
  Widget build(BuildContext context) {
    final sp = context.ds.space;
    Widget gap() => SizedBox(height: sp.x6);
    return ListView(
      padding: sp.screenPadding,
      children: [
        const _Section('العلامة', child: _MarkDemo()),
        gap(),
        const _Section('الأزرار', child: _ButtonsDemo()),
        gap(),
        const _Section('بطاقة الآن', child: _NowDemo()),
        gap(),
        const _Section('الصلوات', child: _PrayerDemo()),
        gap(),
        const _Section('العادات', child: _HabitsDemo()),
        gap(),
        const _Section('العدّاد', child: _StepperDemo()),
        gap(),
        const _Section('الشرائح', child: _ChipsDemo()),
        gap(),
        const _Section('لوحة الأرقام', child: _KeypadDemo()),
        gap(),
        const _Section('التقدّم', child: _ProgressDemo()),
        gap(),
        const _Section('القوائم', child: _ListDemo()),
        gap(),
        const _Section('الحالات', child: _StatesDemo()),
        gap(),
        const _SheetDemo(),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DsSectionTitle(title, large: true),
      SizedBox(height: context.ds.space.x3),
      child,
    ],
  );
}

class _MarkDemo extends StatelessWidget {
  const _MarkDemo();

  @override
  Widget build(BuildContext context) => const Wrap(
    spacing: 16,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      DaabMark(size: 72, variant: DaabMarkVariant.tile),
      DaabMark(size: 56),
      DaabMark(size: 32, variant: DaabMarkVariant.mono),
      DaabMark(size: 24),
    ],
  );
}

class _ButtonsDemo extends StatelessWidget {
  const _ButtonsDemo();

  @override
  Widget build(BuildContext context) {
    void noop() {}
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        DsButton(label: 'سجّل', onPressed: noop, icon: DsIcons.check),
        DsButton(
          label: 'إلغاء',
          onPressed: noop,
          variant: DsButtonVariant.secondary,
        ),
        DsButton(
          label: 'كلها',
          onPressed: noop,
          variant: DsButtonVariant.ghost,
        ),
        DsButton(
          label: 'امسح كل شي',
          onPressed: noop,
          variant: DsButtonVariant.danger,
        ),
        const DsButton(label: 'معطّل', onPressed: null),
        DsButton(label: 'حفظ', onPressed: noop, loading: true),
        DsButton(
          label: 'صلّيت الظهر',
          onPressed: noop,
          size: DsButtonSize.large,
          expand: true,
        ),
        DsIconButton(
          icon: DsIcons.gear,
          semanticLabel: 'الإعدادات',
          onPressed: noop,
        ),
        DsIconButton(
          icon: DsIcons.x,
          semanticLabel: 'سكّر',
          onPressed: noop,
          variant: DsIconButtonVariant.tonal,
        ),
        DsIconButton(
          icon: DsIconsBold.plus,
          semanticLabel: 'ضيف',
          onPressed: noop,
          variant: DsIconButtonVariant.filled,
        ),
      ],
    );
  }
}

class _NowDemo extends StatelessWidget {
  const _NowDemo();

  @override
  Widget build(BuildContext context) => DsNowCard(
    title: 'الظهر أذّن من ١٢ د',
    subtitle: 'العصر بعد ٢:٤٨',
    actionLabel: 'صلّيت الظهر',
    actionIcon: DsIcons.check,
    onAction: () {},
    secondaryLabel: 'بوقت تاني',
    onSecondary: () {},
  );
}

class _PrayerDemo extends StatefulWidget {
  const _PrayerDemo();

  @override
  State<_PrayerDemo> createState() => _PrayerDemoState();
}

class _PrayerDemoState extends State<_PrayerDemo> {
  final _states = [
    DsPrayerState.doneOnTime,
    DsPrayerState.doneLate,
    DsPrayerState.missed,
    DsPrayerState.next,
    DsPrayerState.upcoming,
  ];
  static const _names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
  static const _times = ['٥:٠٤', '١١:٤٧', '٢:٣٦', '٤:٥٥', '٦:١٧'];

  @override
  Widget build(BuildContext context) => DsPrayerStrip(
    items: [
      for (var i = 0; i < 5; i++)
        DsPrayerItem(name: _names[i], time: _times[i], state: _states[i]),
    ],
    onTap: (i) => setState(
      () => _states[i] = _states[i].isDone
          ? DsPrayerState.next
          : DsPrayerState.doneOnTime,
    ),
  );
}

class _HabitsDemo extends StatefulWidget {
  const _HabitsDemo();

  @override
  State<_HabitsDemo> createState() => _HabitsDemoState();
}

class _HabitsDemoState extends State<_HabitsDemo> {
  int _pages = 2;
  bool _gym = false;

  @override
  Widget build(BuildContext context) {
    final gap = context.ds.space.x2;
    return Row(
      children: [
        Expanded(
          child: DsHabitTile(
            icon: DsIcons.bookOpen,
            activeIcon: DsIconsFill.bookOpen,
            title: 'قرآن',
            value: arNum(_pages),
            caption: 'صفحات',
            done: _pages > 0,
            onTap: () => setState(() => _pages++),
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          child: DsHabitTile(
            icon: DsIcons.barbell,
            activeIcon: DsIconsFill.barbell,
            title: 'جيم',
            value: _gym ? 'تم' : 'اليوم!',
            highlight: !_gym,
            done: _gym,
            haptic: DsHaptic.log,
            onTap: () => setState(() => _gym = !_gym),
          ),
        ),
        SizedBox(width: gap),
        const Expanded(
          child: DsHabitTile(
            icon: DsIcons.wallet,
            title: 'مصروف',
            value: '١٢٠ ج.م',
          ),
        ),
      ],
    );
  }
}

class _StepperDemo extends StatefulWidget {
  const _StepperDemo();

  @override
  State<_StepperDemo> createState() => _StepperDemoState();
}

class _StepperDemoState extends State<_StepperDemo> {
  int _v = 2;
  bool _notify = true;

  @override
  Widget build(BuildContext context) => DsCard(
    padding: EdgeInsetsDirectional.zero,
    child: Column(
      children: [
        Padding(
          padding: EdgeInsetsDirectional.all(context.ds.space.x4),
          child: DsStepper(
            value: _v,
            label: 'القرآن',
            unit: 'صفحات',
            max: 604,
            onChanged: (v) => setState(() => _v = v),
          ),
        ),
        DsToggleTile(
          title: 'تذكير الفجر',
          subtitle: 'وقت الأذان',
          icon: DsIcons.bell,
          value: _notify,
          onChanged: (v) => setState(() => _notify = v),
        ),
      ],
    ),
  );
}

class _ChipsDemo extends StatefulWidget {
  const _ChipsDemo();

  @override
  State<_ChipsDemo> createState() => _ChipsDemoState();
}

class _ChipsDemoState extends State<_ChipsDemo> {
  String _sel = 'food';

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      DsChip(
        label: 'أكل',
        icon: DsIcons.forkKnife,
        selectedIcon: DsIconsFill.forkKnife,
        selected: _sel == 'food',
        large: true,
        onSelected: (_) => setState(() => _sel = 'food'),
      ),
      DsChip(
        label: 'قهوة',
        icon: DsIcons.coffee,
        selectedIcon: DsIconsFill.coffee,
        selected: _sel == 'coffee',
        large: true,
        onSelected: (_) => setState(() => _sel = 'coffee'),
      ),
      DsChip(
        label: 'الدين',
        areaId: 'religion',
        selected: true,
        onSelected: (_) {},
      ),
      DsChip(label: 'المال', areaId: 'money', onSelected: (_) {}),
      DsChip(label: 'خلص', selected: true, onSelected: (_) {}),
      const DsChip(label: 'معطّل', enabled: false),
    ],
  );
}

class _KeypadDemo extends StatefulWidget {
  const _KeypadDemo();

  @override
  State<_KeypadDemo> createState() => _KeypadDemoState();
}

class _KeypadDemoState extends State<_KeypadDemo> {
  String _value = '120';

  @override
  Widget build(BuildContext context) => DsCard(
    child: Column(
      children: [
        DsAmountDisplay(value: _value, unit: 'ج.م'),
        SizedBox(height: context.ds.space.x3),
        DsNumericKeypad(
          value: _value,
          onChanged: (v) => setState(() => _value = v),
        ),
      ],
    ),
  );
}

class _ProgressDemo extends StatelessWidget {
  const _ProgressDemo();

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Row(
      children: [
        DsProgressRing(
          value: 0.6,
          size: 72,
          semanticLabel: 'هالأسبوع',
          child: Text('٣/٥', style: ds.type.numeric(ds.type.label)),
        ),
        SizedBox(width: ds.space.x4),
        Expanded(
          child: Column(
            children: [
              const DsProgressBar(value: 0.35, semanticLabel: 'المال'),
              SizedBox(height: ds.space.x3),
              DsProgressBar(
                value: 0.8,
                color: ds.colors.area('religion'),
                semanticLabel: 'الدين',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ListDemo extends StatefulWidget {
  const _ListDemo();

  @override
  State<_ListDemo> createState() => _ListDemoState();
}

class _ListDemoState extends State<_ListDemo> {
  final _rows = ['أكل', 'مواصلات', 'قهوة'];

  @override
  Widget build(BuildContext context) => DsCard(
    title: 'مصاريف اليوم',
    padding: EdgeInsetsDirectional.symmetric(vertical: context.ds.space.x3),
    trailing: Text(
      '٢٠٠ ج.م',
      style: context.ds.type.numeric(context.ds.type.label),
    ),
    child: Column(
      children: [
        for (final r in _rows)
          DsListRow(
            key: ValueKey(r),
            deleteKey: ValueKey('del-$r'),
            title: r,
            subtitle: '١:١٠ م',
            leadingIcon: DsIcons.wallet,
            trailingText: '٨٥ ج.م',
            onDelete: () {
              setState(() => _rows.remove(r));
              showDsUndoSnackBar(
                context,
                message: 'انحذف: $r',
                onUndo: () => setState(() => _rows.add(r)),
              );
            },
          ),
      ],
    ),
  );
}

class _StatesDemo extends StatelessWidget {
  const _StatesDemo();

  @override
  Widget build(BuildContext context) {
    final sp = context.ds.space;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DsOfflineBanner(pendingCount: 3),
        SizedBox(height: sp.x3),
        DsCard(
          child: DsEmptyState(
            message: 'ولا قرش طلع اليوم. حلو.',
            icon: DsIconsDuotone.wallet,
            actionLabel: 'ضيف مصروف',
            onAction: () {},
            compact: true,
          ),
        ),
        SizedBox(height: sp.x3),
        DsCard(child: DsErrorState(onRetry: () {}, compact: true)),
        SizedBox(height: sp.x3),
        const DsCard(
          child: DsEmptyState(
            message: 'البذرة مزروعة. البداية الأحد.',
            illustration: DaabMark(size: 80),
            compact: true,
          ),
        ),
        SizedBox(height: sp.x3),
        const DsSkeleton(height: 20, width: 160),
        SizedBox(height: sp.x2),
        const DsSkeleton(height: 56),
      ],
    );
  }
}

class _SheetDemo extends StatelessWidget {
  const _SheetDemo();

  @override
  Widget build(BuildContext context) => DsButton(
    label: 'افتح Sheet',
    variant: DsButtonVariant.secondary,
    expand: true,
    onPressed: () => showDsSheet<void>(
      context: context,
      title: 'مصروف',
      builder: (_) => const _KeypadDemo(),
    ),
  );
}
