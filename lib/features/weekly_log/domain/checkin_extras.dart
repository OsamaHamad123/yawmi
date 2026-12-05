import 'package:equatable/equatable.dart';

import 'weekly_log_models.dart';

/// The check-in's optional answers that live in their own tables: area
/// counters (K1) and the monthly body check-in (G3). Wins (K5) stay on
/// `WeeklyCheckin` because they also feed `weekly_reviews.wins`.
class CheckinExtras extends Equatable {
  const CheckinExtras({
    this.counters = const {},
    this.notes = const {},
    this.weightKg,
    this.waistCm,
    this.energy,
  });

  /// What was saved before for this week / month (re-opening the check-in).
  factory CheckinExtras.fromSaved({
    required Iterable<AreaCounterEntry> counters,
    BodyCheckin? body,
  }) => CheckinExtras(
    counters: {
      for (final c in counters)
        if (c.counts.isNotEmpty) c.areaId: Map.unmodifiable(c.counts),
    },
    notes: {
      for (final c in counters)
        if ((c.note ?? '').isNotEmpty) c.areaId: c.note!,
    },
    weightKg: body?.weightKg,
    waistCm: body?.waistCm,
    energy: body?.energy,
  );

  /// areaId -> counter key -> value. A missing key = not answered.
  final Map<String, Map<String, num>> counters;

  /// areaId -> "إيه اللي نفع؟".
  final Map<String, String> notes;
  final double? weightKg;
  final double? waistCm;
  final int? energy;

  num? counter(String areaId, String key) => counters[areaId]?[key];

  bool hasCountersFor(Iterable<String> areaIds) => areaIds.any(
    (a) => (counters[a]?.isNotEmpty ?? false) || (notes[a]?.trim().isNotEmpty ?? false),
  );

  bool get hasBody => weightKg != null || waistCm != null || energy != null;

  CheckinExtras withCounter(String areaId, String key, num? value) {
    final area = {...?counters[areaId]};
    if (value == null) {
      area.remove(key);
    } else {
      area[key] = value;
    }
    return _copy(counters: {...counters, areaId: area});
  }

  CheckinExtras withNote(String areaId, String note) =>
      _copy(notes: {...notes, areaId: note});

  CheckinExtras withWeight(double? v) => _body(weightKg: v, waistCm: waistCm, energy: energy);

  CheckinExtras withWaist(double? v) => _body(weightKg: weightKg, waistCm: v, energy: energy);

  /// Tapping the selected value again clears it.
  CheckinExtras withEnergy(int? v) => _body(weightKg: weightKg, waistCm: waistCm, energy: v);

  CheckinExtras _copy({Map<String, Map<String, num>>? counters, Map<String, String>? notes}) =>
      CheckinExtras(
        counters: counters ?? this.counters,
        notes: notes ?? this.notes,
        weightKg: weightKg,
        waistCm: waistCm,
        energy: energy,
      );

  CheckinExtras _body({double? weightKg, double? waistCm, int? energy}) => CheckinExtras(
    counters: counters,
    notes: notes,
    weightKg: weightKg,
    waistCm: waistCm,
    energy: energy,
  );

  /// The row to save for [areaId], or null when nothing was ever typed
  /// for it (no empty rows on the server).
  AreaCounterEntry? entryFor({
    required String userId,
    required DateTime weekStart,
    required String areaId,
    required bool existed,
  }) {
    final counts = counters[areaId] ?? const <String, num>{};
    final note = notes[areaId]?.trim() ?? '';
    if (counts.isEmpty && note.isEmpty && !existed) return null;
    return AreaCounterEntry(
      userId: userId,
      weekStart: weekStart,
      areaId: areaId,
      counts: counts,
      note: note.isEmpty ? null : note,
    );
  }

  @override
  List<Object?> get props => [counters, notes, weightKg, waistCm, energy];
}
