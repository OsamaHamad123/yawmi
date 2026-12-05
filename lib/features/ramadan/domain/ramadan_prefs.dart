import 'package:equatable/equatable.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/time/hijri_date.dart';

/// Ramadan mode switch (02-features F4): follow the Hijri calendar, or
/// force it on / off (e.g. the official start differs from the formula).
enum RamadanMode { auto, on, off }

/// Hijri date + Ramadan mode settings.
///
/// Device-only (LocalStore `settings` box), like [NotificationPrefs]: the
/// Hijri offset and reminders are about this phone's view of the calendar,
/// nothing the Friday review or another device needs.
class RamadanPrefs extends Equatable {
  const RamadanPrefs({
    this.hijriAdjust = 0,
    this.mode = RamadanMode.auto,
    this.suhoorReminder = true,
    this.suhoorMinutes = defaultSuhoorMinutes,
    this.quranTarget = defaultQuranTarget,
  });

  static const defaults = RamadanPrefs();

  /// Settings offers -2..+2 days (moon sighting vs the arithmetic calendar).
  static const maxAdjust = 2;

  /// "السحور قبل الفجر بنص ساعة" (roadmaps/01 week 10) + time to eat.
  static const defaultSuhoorMinutes = 45;

  /// Ramadan daily Quran target in pages: 10 = half a khatma (the plan's
  /// minimum), 20 = a full one. 0 = no special target.
  static const defaultQuranTarget = 10;
  static const quranTargets = [0, 10, 20];

  static const adjustKey = 'hijri.adjust';
  static const modeKey = 'ramadan.mode';
  static const suhoorKey = 'ramadan.suhoor_reminder';
  static const suhoorMinutesKey = 'ramadan.suhoor_minutes';
  static const quranTargetKey = 'ramadan.quran_target';

  /// Days added to the computed Hijri date, -2..2.
  final int hijriAdjust;
  final RamadanMode mode;
  final bool suhoorReminder;
  final int suhoorMinutes;
  final int quranTarget;

  HijriDate hijriOf(DateTime date) => HijriDate.fromDate(date, adjustDays: hijriAdjust);

  /// Whether Ramadan mode is on for the civil [date].
  bool isOn(DateTime date) => switch (mode) {
    RamadanMode.on => true,
    RamadanMode.off => false,
    RamadanMode.auto => hijriOf(date).isRamadan,
  };

  static int clampAdjust(int v) => v.clamp(-maxAdjust, maxAdjust);

  /// Missing or unknown values fall back to [defaults].
  factory RamadanPrefs.fromStore(LocalStore store) => RamadanPrefs(
    hijriAdjust: clampAdjust(store.getInt(adjustKey) ?? 0),
    mode: RamadanMode.values.asNameMap()[store.getString(modeKey)] ?? defaults.mode,
    suhoorReminder: store.getBool(suhoorKey) ?? defaults.suhoorReminder,
    suhoorMinutes: store.getInt(suhoorMinutesKey) ?? defaultSuhoorMinutes,
    quranTarget: store.getInt(quranTargetKey) ?? defaultQuranTarget,
  );

  Future<void> saveTo(LocalStore store) async {
    await store.setInt(adjustKey, hijriAdjust);
    await store.setString(modeKey, mode.name);
    await store.setBool(suhoorKey, value: suhoorReminder);
    await store.setInt(suhoorMinutesKey, suhoorMinutes);
    await store.setInt(quranTargetKey, quranTarget);
  }

  RamadanPrefs copyWith({
    int? hijriAdjust,
    RamadanMode? mode,
    bool? suhoorReminder,
    int? suhoorMinutes,
    int? quranTarget,
  }) => RamadanPrefs(
    hijriAdjust: clampAdjust(hijriAdjust ?? this.hijriAdjust),
    mode: mode ?? this.mode,
    suhoorReminder: suhoorReminder ?? this.suhoorReminder,
    suhoorMinutes: suhoorMinutes ?? this.suhoorMinutes,
    quranTarget: quranTarget ?? this.quranTarget,
  );

  @override
  List<Object?> get props => [hijriAdjust, mode, suhoorReminder, suhoorMinutes, quranTarget];
}
