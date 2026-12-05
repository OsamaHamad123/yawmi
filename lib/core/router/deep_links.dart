import 'package:equatable/equatable.dart';

import '../prayer/prayer_times_service.dart';
import 'quick_log.dart';
import 'routes.dart';

/// What an incoming link asks for.
sealed class DeepLink extends Equatable {
  const DeepLink();
}

/// Open an in-app location (a tab).
final class OpenLocation extends DeepLink {
  const OpenLocation(this.location);
  final String location;

  @override
  List<Object?> get props => [location];
}

/// Open the Today tab and then the quick-log UI for [request].
final class QuickLogLink extends DeepLink {
  const QuickLogLink(this.request);
  final QuickLogRequest request;

  @override
  List<Object?> get props => [request];
}

/// Parses `daab://…` links (Android intent filter, app shortcuts, widget,
/// notifications) and their in-app path form (`/log/expense`).
///
/// Accepted:
/// * `daab://today` · `daab://week` · `daab://money` · `daab://progress`
/// * `daab://log/<kind>` with kind = [QuickLogKind.slug]
/// * `daab://log/prayer?name=asr` (also `daab://log/prayer/asr`); a missing
///   or unknown name (or `next`) means "the prayer due now"
/// * the same with the legacy `yawmi://` scheme (named in 03-ux), and
///   `/log/...` paths without a scheme.
///
/// Why handle the scheme here and not with go_router paths? For
/// `daab://log/expense`, Android hands Flutter the whole URI, and the
/// first segment (`log`) is the URI *host*, so go_router would only see
/// `/expense`. Reading host + path segments ourselves keeps both forms working.
abstract final class DeepLinks {
  static const scheme = 'daab';
  static const legacyScheme = 'yawmi';

  static const _tabs = {
    'today': Routes.today,
    'week': Routes.week,
    'money': Routes.money,
    'progress': Routes.progress,
  };

  /// Null when [uri] is an ordinary in-app location (let the router match it).
  static DeepLink? parse(Uri uri) {
    final List<String> segments;
    if (uri.scheme == scheme || uri.scheme == legacyScheme) {
      segments = [
        if (uri.host.isNotEmpty) uri.host,
        ...uri.pathSegments,
      ].where((s) => s.isNotEmpty).toList();
      if (segments.isEmpty) return const OpenLocation(Routes.today);
    } else {
      if (uri.hasScheme) return null; // someone else's link
      if (uri.pathSegments.isEmpty || uri.pathSegments.first != 'log') return null;
      segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    }

    final first = segments.first.toLowerCase();
    if (first == 'log') {
      final kind = QuickLogKind.bySlug(segments.length > 1 ? segments[1].toLowerCase() : null);
      if (kind == null) return const OpenLocation(Routes.today);
      Prayer? prayer;
      if (kind == QuickLogKind.prayer) {
        final name = uri.queryParameters['name'] ?? (segments.length > 2 ? segments[2] : null);
        prayer = Prayer.values.asNameMap()[name?.toLowerCase()];
      }
      return QuickLogLink(QuickLogRequest(kind, prayer: prayer));
    }
    return OpenLocation(_tabs[first] ?? Routes.today);
  }
}
