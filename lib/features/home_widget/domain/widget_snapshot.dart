import 'package:equatable/equatable.dart';

import '../../../core/l10n/home_widget_strings.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import '../../notifications/domain/day_action.dart';

/// One prayer as the widget shows it.
class WidgetPrayer extends Equatable {
  const WidgetPrayer({required this.prayer, required this.at, this.done = false});

  final Prayer prayer;
  final DateTime at;
  final bool done;

  WidgetPrayer copyWith({bool? done}) =>
      WidgetPrayer(prayer: prayer, at: at, done: done ?? this.done);

  Map<String, Object?> toJson() => {
    'id': prayer.name,
    'label': label(prayer),
    'time': HomeWidgetStrings.clock(at),
    'at': at.millisecondsSinceEpoch,
    'done': done,
  };

  static WidgetPrayer? fromJson(Object? json) {
    if (json is! Map) return null;
    final p = Prayer.values.asNameMap()[json['id']];
    final at = json['at'];
    if (p == null || at is! int) return null;
    return WidgetPrayer(
      prayer: p,
      at: DateTime.fromMillisecondsSinceEpoch(at),
      done: json['done'] == true,
    );
  }

  static String label(Prayer p) => switch (p) {
    Prayer.fajr => HomeWidgetStrings.fajr,
    Prayer.dhuhr => HomeWidgetStrings.dhuhr,
    Prayer.asr => HomeWidgetStrings.asr,
    Prayer.maghrib => HomeWidgetStrings.maghrib,
    Prayer.isha => HomeWidgetStrings.isha,
  };

  @override
  List<Object?> get props => [prayer, at, done];
}

/// One logical day of widget content, shown while `from <= now < until`.
///
/// The window starts at that day's Fajr (or 05:00, whichever is earlier),
/// so a summer Fajr at 03:30 is already loggable on the new day, while an
/// Isha logged at 00:30 still lands on the previous day, like the
/// notification button does.
class WidgetFrame extends Equatable {
  const WidgetFrame({
    required this.date,
    required this.from,
    required this.until,
    required this.prayers,
    this.quranPages = 0,
    this.gym = false,
  });

  final DateTime date;
  final DateTime from;
  final DateTime until;
  final List<WidgetPrayer> prayers;
  final int quranPages;
  final bool gym;

  int get doneCount => prayers.where((p) => p.done).length;

  WidgetFrame markPrayer(Prayer prayer) =>
      _copy(prayers: [for (final p in prayers) p.prayer == prayer ? p.copyWith(done: true) : p]);

  /// A settled background action drawn on this frame (prayer / Quran /
  /// gym); other actions change nothing the widget shows.
  WidgetFrame apply(DayAction action) => switch (action) {
    PrayerDone(:final mark) => markPrayer(mark.prayer),
    QuranPagesAtLeast(:final pages) when pages > quranPages => _copy(quranPages: pages),
    GymDone() => _copy(gym: true),
    _ => this,
  };

  WidgetFrame _copy({List<WidgetPrayer>? prayers, int? quranPages, bool? gym}) => WidgetFrame(
    date: date,
    from: from,
    until: until,
    prayers: prayers ?? this.prayers,
    quranPages: quranPages ?? this.quranPages,
    gym: gym ?? this.gym,
  );

  /// Raw fields plus the display strings Kotlin renders as-is (Arabic,
  /// Arabic-Indic digits), so the Android side never formats numbers.
  Map<String, Object?> toJson() => {
    'date': Dates.key(date),
    'from': from.millisecondsSinceEpoch,
    'until': until.millisecondsSinceEpoch,
    'title': HomeWidgetStrings.title(date.weekday),
    'doneLabel': HomeWidgetStrings.prayersDone(doneCount, prayers.length),
    'allDone': doneCount == prayers.length,
    'quranPages': quranPages,
    'quranLabel': HomeWidgetStrings.quranButton(quranPages),
    'gym': gym,
    'gymLabel': HomeWidgetStrings.gymButton(done: gym),
    'prayers': [for (final p in prayers) p.toJson()],
  };

  static WidgetFrame? fromJson(Object? json) {
    if (json is! Map) return null;
    final date = DateTime.tryParse('${json['date']}');
    final from = json['from'];
    final until = json['until'];
    final prayers = json['prayers'];
    if (date == null || from is! int || until is! int || prayers is! List) return null;
    final parsed = prayers.map(WidgetPrayer.fromJson).whereType<WidgetPrayer>().toList();
    if (parsed.length != Prayer.values.length) return null;
    final pages = json['quranPages'];
    return WidgetFrame(
      date: Dates.dateOnly(date),
      from: DateTime.fromMillisecondsSinceEpoch(from),
      until: DateTime.fromMillisecondsSinceEpoch(until),
      prayers: parsed,
      quranPages: pages is int ? pages : 0,
      gym: json['gym'] == true,
    );
  }

  @override
  List<Object?> get props => [date, from, until, prayers, quranPages, gym];
}

/// Everything the Android widget needs, written as one JSON string so the
/// Kotlin side reads a consistent snapshot (no half-updated keys).
///
/// It holds several days ahead: the widget picks the frame for "now" when it
/// renders, so it stays right across midnight and Fajr even if the app isn't
/// opened for days.
class WidgetSnapshot extends Equatable {
  const WidgetSnapshot({required this.signedIn, this.frames = const []});

  const WidgetSnapshot.signedOut() : this(signedIn: false);

  /// Bump when the JSON shape changes incompatibly (Kotlin checks it).
  static const version = 1;

  final bool signedIn;
  final List<WidgetFrame> frames;

  /// Marks [prayer] on [date] (a no-op if that day isn't in the snapshot).
  WidgetSnapshot markPrayer(DateTime date, Prayer prayer) {
    final key = Dates.key(date);
    return WidgetSnapshot(
      signedIn: signedIn,
      frames: [for (final f in frames) Dates.key(f.date) == key ? f.markPrayer(prayer) : f],
    );
  }

  /// Draws a settled background [action] on its day's frame (a no-op if
  /// that day isn't in the snapshot).
  WidgetSnapshot apply(DayAction action) {
    final key = Dates.key(action.date);
    return WidgetSnapshot(
      signedIn: signedIn,
      frames: [for (final f in frames) Dates.key(f.date) == key ? f.apply(action) : f],
    );
  }

  /// Moments the widget's content changes on its own (a frame starts, a
  /// prayer time comes), after [now]; the widget is re-rendered at each.
  List<DateTime> changeTimes(DateTime now) {
    final out = <DateTime>{
      for (final f in frames) ...[f.from, f.until, for (final p in f.prayers) p.at],
    }.where((t) => t.isAfter(now)).toList()..sort();
    return out;
  }

  Map<String, Object?> toJson() => {
    'v': version,
    'signedIn': signedIn,
    'frames': [for (final f in frames) f.toJson()],
  };

  /// Null if [json] is missing, malformed or from another [version].
  static WidgetSnapshot? fromJson(Object? json) {
    if (json is! Map || json['v'] != version) return null;
    final frames = json['frames'];
    return WidgetSnapshot(
      signedIn: json['signedIn'] == true,
      frames: frames is List
          ? frames.map(WidgetFrame.fromJson).whereType<WidgetFrame>().toList()
          : const [],
    );
  }

  @override
  List<Object?> get props => [signedIn, frames];
}
