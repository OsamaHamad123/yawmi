import 'package:flutter/material.dart';

import '../../l10n/design_system_strings.dart';
import '../tokens/tokens.dart';
import 'ds_button.dart';
import 'ds_icon.dart';
import 'ds_icons.dart';

/// Flat two-tone spot illustration (brand §7): a `surface2` disc, a Phosphor
/// duotone icon in primary, and the amber "Fajr dot". No faces, no people.
class DsSpotIllustration extends StatelessWidget {
  const DsSpotIllustration({
    super.key,
    required this.icon,
    this.size = 120,
    this.fajrDot = true,
  });

  /// Prefer `DsIconsDuotone.*`.
  final DsDuotone icon;
  final double size;
  final bool fajrDot;

  @override
  Widget build(BuildContext context) {
    final c = context.ds.colors;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.surface2,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Center(
              child: DsDuotoneIcon(icon, size: size * 0.46, color: c.primary),
            ),
            if (fajrDot)
              PositionedDirectional(
                top: size * 0.16,
                end: size * 0.16,
                child: Container(
                  width: size * 0.1,
                  height: size * 0.1,
                  decoration: BoxDecoration(
                    color: c.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One sentence + at most one action (UX §4.10). No blame in the copy.
class DsEmptyState extends StatelessWidget {
  const DsEmptyState({
    super.key,
    this.message = DsStrings.empty,
    this.icon,
    this.illustration,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final String message;

  /// Icon for the default [DsSpotIllustration] (default: duotone sprout).
  final DsDuotone? icon;

  /// Custom illustration (e.g. `DaabMark`); wins over [icon].
  final Widget? illustration;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Inside a card: smaller illustration (80dp), less padding.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return _StateLayout(
      compact: compact,
      illustration:
          illustration ??
          DsSpotIllustration(
            icon: icon ?? DsIconsDuotone.plant,
            size: compact ? 80 : 120,
          ),
      message: Text(
        message,
        textAlign: TextAlign.center,
        style: ds.type.bodyL.copyWith(color: ds.colors.inkMuted),
      ),
      action: actionLabel == null || onAction == null
          ? null
          : DsButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: DsButtonVariant.secondary,
            ),
    );
  }
}

/// Load failed and nothing is cached. Neutral (no red): technical errors
/// are not the user's fault.
class DsErrorState extends StatelessWidget {
  const DsErrorState({
    super.key,
    this.message = DsStrings.loadError,
    this.onRetry,
    this.retryLabel = DsStrings.retry,
    this.compact = false,
  });

  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return _StateLayout(
      compact: compact,
      illustration: DsSpotIllustration(
        icon: DsIconsDuotone.cloudSlash,
        size: compact ? 80 : 120,
        fajrDot: false,
      ),
      message: Semantics(
        liveRegion: true,
        child: Text(message, textAlign: TextAlign.center, style: ds.type.bodyL),
      ),
      action: onRetry == null
          ? null
          : DsButton(
              label: retryLabel,
              onPressed: onRetry,
              icon: DsIcons.arrowClockwise,
            ),
    );
  }
}

class _StateLayout extends StatelessWidget {
  const _StateLayout({
    required this.illustration,
    required this.message,
    required this.action,
    required this.compact,
  });

  final Widget illustration;
  final Widget message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final sp = context.ds.space;
    return Center(
      child: Padding(
        padding: EdgeInsetsDirectional.all(compact ? sp.x4 : sp.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            illustration,
            SizedBox(height: sp.x4),
            message,
            if (action != null) ...[SizedBox(height: sp.x4), action!],
          ],
        ),
      ),
    );
  }
}

/// Centered spinner. Only for the very first load without cache; after
/// that the UI shows cached data and refreshes silently (UX §4.10). Prefer
/// [DsSkeleton] blocks shaped like the content.
class DsLoading extends StatelessWidget {
  const DsLoading({super.key, this.message});

  /// Optional line under the spinner.
  final String? message;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Center(
      child: Semantics(
        liveRegion: true,
        label: message ?? DsStrings.loading,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: ds.colors.primary,
                backgroundColor: ds.colors.surface2,
              ),
            ),
            if (message != null) ...[
              SizedBox(height: ds.space.x3),
              ExcludeSemantics(
                child: Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: ds.type.body.copyWith(color: ds.colors.inkMuted),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Static placeholder block (no shimmer: nothing animates forever, which
/// also keeps `pumpAndSettle` usable in screen tests).
class DsSkeleton extends StatelessWidget {
  const DsSkeleton({super.key, this.width, this.height = 16, this.radius});

  final double? width;
  final double height;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: ds.colors.surface2,
          borderRadius: BorderRadius.circular(radius ?? ds.radii.xs),
        ),
      ),
    );
  }
}

/// "Saved on your phone, will upload when online." Neutral, never an
/// error. A polite live region so TalkBack announces it once.
class DsOfflineBanner extends StatelessWidget {
  const DsOfflineBanner({
    super.key,
    this.pendingCount,
    this.message,
    this.onTap,
  });

  /// Pending writes; changes the copy when > 0.
  final int? pendingCount;

  /// Overrides the default copy.
  final String? message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final text =
        message ??
        (pendingCount != null && pendingCount! > 0
            ? DsStrings.offlinePending(pendingCount!)
            : DsStrings.offline);
    return Semantics(
      liveRegion: true,
      container: true,
      button: onTap != null,
      child: Material(
        color: c.surface2,
        borderRadius: ds.radii.buttonBorder,
        child: InkWell(
          onTap: onTap,
          borderRadius: ds.radii.buttonBorder,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: ds.space.minTouch),
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: ds.space.x4,
                vertical: ds.space.x2,
              ),
              child: Row(
                children: [
                  DsIcon(DsIcons.cloudSlash, size: 20, color: c.inkMuted),
                  SizedBox(width: ds.space.x3),
                  Expanded(child: Text(text, style: ds.type.body)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
