import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/strings_ar.dart';
import 'app_lock_cubit.dart';

/// Wraps the whole app (MaterialApp.builder): follows the app lifecycle and
/// covers everything with [AppLockScreen] while locked. The app below stays
/// mounted (no state lost), it is just hidden and not focusable.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.cubit, required this.child});

  final AppLockCubit cubit;
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.cubit.start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        widget.cubit.onBackground();
      case AppLifecycleState.resumed:
        unawaited(widget.cubit.onResume());
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.cubit,
    child: BlocBuilder<AppLockCubit, AppLockState>(
      buildWhen: (a, b) =>
          a.locked != b.locked || a.authenticating != b.authenticating,
      builder: (context, s) => Stack(
        children: [
          ExcludeFocus(
            excluding: s.locked,
            child: ExcludeSemantics(excluding: s.locked, child: widget.child),
          ),
          if (s.locked) const Positioned.fill(child: AppLockScreen()),
        ],
      ),
    ),
  );
}

/// Opaque cover: the mark, "دأب مقفول", and an unlock button (the prompt
/// opens by itself; the button is for after a cancel).
class AppLockScreen extends StatelessWidget {
  const AppLockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final s = context.watch<AppLockCubit>().state;
    return Material(
      color: ds.colors.bg,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(ds.space.screen),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const DaabMark(size: 88),
                SizedBox(height: ds.space.x5),
                Text(SettingsStrings.appLockLocked, style: ds.type.title),
                SizedBox(height: ds.space.x6),
                DsButton(
                  label: SettingsStrings.appLockUnlock,
                  icon: DsIcons.lock,
                  size: DsButtonSize.large,
                  loading: s.authenticating,
                  onPressed: () =>
                      unawaited(context.read<AppLockCubit>().unlock()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
