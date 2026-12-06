import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/strings_ar.dart';
import 'quick_log.dart';
import 'shell/quick_log_sheet.dart';

/// Bottom navigation: 4 tabs + a central quick-log (+) button.
///
/// RTL, so the first item (Today) sits on the right:
/// اليوم · الأسبوع · (+) · الفلوس · التقدّم.
///
/// The (+) is a NavigationBar destination that never becomes "selected":
/// tapping it opens [QuickLogSheet] instead of switching branch. That keeps
/// one widget (same height, same TalkBack traversal) instead of a FAB
/// floating over a BottomAppBar notch.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.shell,
    required this.quickLog,
    required this.pendingQuickLog,
  });

  final StatefulNavigationShell shell;
  final QuickLogRegistry quickLog;
  final PendingQuickLog pendingQuickLog;

  /// Index of the (+) among the NavigationBar destinations.
  static const quickLogSlot = 2;

  /// Branch index (today 0, week 1, money 2, progress 3) → bar index.
  static int navIndexForBranch(int branch) => branch < quickLogSlot ? branch : branch + 1;

  /// Bar index → branch index, or null for the (+) slot.
  static int? branchForNavIndex(int index) {
    if (index == quickLogSlot) return null;
    return index < quickLogSlot ? index : index - 1;
  }

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  @override
  void initState() {
    super.initState();
    widget.pendingQuickLog.addListener(_schedulePending);
    _schedulePending();
  }

  @override
  void didUpdateWidget(HomeShell old) {
    super.didUpdateWidget(old);
    if (old.pendingQuickLog != widget.pendingQuickLog) {
      old.pendingQuickLog.removeListener(_schedulePending);
      widget.pendingQuickLog.addListener(_schedulePending);
    }
  }

  @override
  void dispose() {
    widget.pendingQuickLog.removeListener(_schedulePending);
    super.dispose();
  }

  /// A deep link / app shortcut asked to log something: open it once this
  /// frame (with the Today tab the redirect switched to) is on screen.
  void _schedulePending() {
    if (widget.pendingQuickLog.value == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final request = widget.pendingQuickLog.take();
      if (request != null) unawaited(widget.quickLog.open(context, request));
    });
    // A post-frame callback alone waits for *some* frame; make sure one comes.
    WidgetsBinding.instance.scheduleFrame();
  }

  void _onSelect(int index) {
    final branch = HomeShell.branchForNavIndex(index);
    if (branch == null) {
      unawaited(showQuickLogSheet(context, widget.quickLog));
      return;
    }
    // Tapping the current tab again pops it back to its root.
    widget.shell.goBranch(branch, initialLocation: branch == widget.shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: widget.shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: HomeShell.navIndexForBranch(widget.shell.currentIndex),
        onDestinationSelected: _onSelect,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.wb_twilight_outlined),
            selectedIcon: Icon(Icons.wb_twilight),
            label: S.navToday,
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_view_week_outlined),
            selectedIcon: Icon(Icons.calendar_view_week),
            label: S.navWeek,
          ),
          NavigationDestination(
            key: const ValueKey('quick-log-button'),
            tooltip: S.quickLogSemantics,
            // The destination already has a label + tooltip; nested
            // semantics made TalkBack read it twice (UX audit 2026-12-06).
            icon: ExcludeSemantics(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                child: Icon(Icons.add, color: scheme.onPrimary, size: 28),
              ),
            ),
            label: S.quickLogLabel,
          ),
          const NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: S.navMoney,
          ),
          const NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: S.navProgress,
          ),
        ],
      ),
    );
  }
}
