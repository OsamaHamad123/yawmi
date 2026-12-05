import 'hifz_week.dart';
import 'quran_progress.dart';

/// Offline-first Quran position (F5) + hifz weeks (F6).
abstract interface class QuranRepository {
  /// Fires on any change to the cached progress / hifz weeks. Bursty.
  Stream<void> get changes;

  /// The signed-in user (empty before the session is restored).
  String get userId;

  /// Null until he sets his position once.
  QuranProgress? cachedProgress();

  /// Every cached hifz week, newest first.
  List<HifzWeek> cachedHifzWeeks();

  /// Pulls both tables; keeps the cache when offline / not migrated yet.
  Future<void> refresh();

  Future<void> saveProgress(QuranProgress progress);

  Future<void> saveHifzWeek(HifzWeek week);
}
