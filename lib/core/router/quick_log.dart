import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../prayer/prayer_times_service.dart';
import '../voice/voice_input.dart';
import 'routes.dart';

/// Things the central (+) sheet, app shortcuts and `daab://log/...` deep
/// links can log. [slug] is the deep-link path segment.
enum QuickLogKind {
  expense('expense'),
  prayer('prayer'),
  quran('quran'),
  gym('gym'),
  focus('focus'),
  english('english'),
  income('income'),
  task('task'),
  sleep('sleep'),

  /// The evening ritual ("سكّر يومك"); not in the (+) sheet, reached from
  /// the 21:30 notification and Today's evening card.
  shutdown('shutdown'),

  /// The nightly catch-up card stack (`/catch-up`); the 21:30 nudge opens
  /// it when something is still unlogged, else it falls through to the
  /// evening ritual.
  catchUp('catch-up'),

  /// A typed line from the (+) sheet ("قهوة ٤٥"); [QuickLogRequest.text]
  /// holds it. Handled by the quick-entry feature.
  entry('entry');

  const QuickLogKind(this.slug);
  final String slug;

  static QuickLogKind? bySlug(String? slug) {
    for (final k in values) {
      if (k.slug == slug) return k;
    }
    return null;
  }
}

/// One "log this" intent. [prayer] is only used by [QuickLogKind.prayer];
/// null there means "the prayer that is due now" (the handler decides).
class QuickLogRequest extends Equatable {
  const QuickLogRequest(this.kind, {this.prayer, this.text});

  final QuickLogKind kind;
  final Prayer? prayer;

  /// The typed line of a [QuickLogKind.entry] request.
  final String? text;

  @override
  List<Object?> get props => [kind, prayer, text];

  @override
  String toString() => 'QuickLogRequest(${kind.slug}${prayer == null ? '' : ', ${prayer!.name}'})';
}

/// Opens the UI for a [QuickLogRequest]. [context] is the shell's context:
/// it has the GoRouter, root Navigator and ScaffoldMessenger, but none of
/// the feature pages' BlocProviders, so a handler must bring its own cubit
/// (e.g. `sl<TodayCubit>()`) or talk to a repository directly.
typedef QuickLogHandler = FutureOr<void> Function(BuildContext context, QuickLogRequest request);

/// Describes a typed (+) line before it is saved ("مصروف ٤٥ ج.م · قهوة").
typedef QuickLogPreview = String? Function(String text);

/// The extension point wave-3 screens plug into.
///
/// ```dart
/// // e.g. in registerTodayFeature(sl) or a page's initState:
/// sl<QuickLogRegistry>().register(QuickLogKind.expense, (context, _) => showExpenseSheet(context));
/// ```
///
/// Until a kind has a handler, [open] falls back to switching to the tab
/// where that thing is logged today (Today / Money / Week).
class QuickLogRegistry {
  final _handlers = <QuickLogKind, QuickLogHandler>{};

  /// What a typed line would save, as one short Arabic line, or null when
  /// it means nothing yet. Set by the quick-entry feature; while null the
  /// (+) sheet shows no text field.
  QuickLogPreview? entryPreview;

  /// True when a line [entryPreview] can't read may still be sent: the
  /// entry handler then asks Claude. The field offers it instead of only
  /// saying "not understood".
  bool entryFallback = false;

  /// Speech to text for the one-line field (a mic button); null = none.
  VoiceInput? voice;

  /// Registers [handler] for [kind] (replacing any previous one). Returns a
  /// callback that unregisters it, if it is still the current handler.
  VoidCallback register(QuickLogKind kind, QuickLogHandler handler) {
    _handlers[kind] = handler;
    return () {
      if (identical(_handlers[kind], handler)) _handlers.remove(kind);
    };
  }

  bool hasHandler(QuickLogKind kind) => _handlers.containsKey(kind);

  Future<void> open(BuildContext context, QuickLogRequest request) async {
    final handler = _handlers[request.kind];
    if (handler != null) {
      await handler(context, request);
      return;
    }
    if (context.mounted) context.go(fallbackLocation(request.kind));
  }

  /// Where a kind is logged before its dedicated sheet exists.
  static String fallbackLocation(QuickLogKind kind) => switch (kind) {
    QuickLogKind.income => Routes.money,
    QuickLogKind.task => Routes.week,
    _ => Routes.today,
  };
}

/// A quick-log that arrived through a deep link / app shortcut and waits for
/// the shell to be on screen (it may arrive before sign-in or onboarding).
/// The router's redirect sets it; [HomeShell] consumes it.
class PendingQuickLog extends ValueNotifier<QuickLogRequest?> {
  PendingQuickLog() : super(null);

  /// Returns the pending request and clears it.
  QuickLogRequest? take() {
    final r = value;
    value = null;
    return r;
  }
}
