import 'package:flutter/material.dart';

import '../design_system/components/ds_card.dart';
import '../design_system/components/ds_states.dart';
import '../l10n/strings_ar.dart';

/// Legacy shims over the design-system components, kept so v1 screens
/// compile and already look "Daab" until wave 3 migrates them.
/// New code: use DsLoading / DsErrorState / DsEmptyState / DsCard.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const DsLoading();
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, this.message, this.onRetry});

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) =>
      DsErrorState(message: message ?? S.genericError, onRetry: onRetry);
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, this.message, this.icon});

  final String? message;

  /// Legacy Material icon; ignored in favour of the default illustration
  /// (Material glyphs don't match the Phosphor duotone style).
  final IconData? icon;

  @override
  Widget build(BuildContext context) =>
      DsEmptyState(message: message ?? S.empty);
}

/// Rounded surface card with an optional title row.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.padding,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) =>
      DsCard(title: title, trailing: trailing, padding: padding, child: child);
}
