import 'dart:async';

import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/quran/domain/hifz_week.dart';
import 'package:yawmi/features/quran/domain/quran_progress.dart';
import 'package:yawmi/features/quran/domain/quran_repository.dart';

/// In-memory QuranRepository: a "cache" plus a "server" refresh() copies in.
class FakeQuranRepository implements QuranRepository {
  QuranProgress? progress;
  final hifz = <String, HifzWeek>{};
  final serverHifz = <HifzWeek>[];
  final savedProgress = <QuranProgress>[];
  final savedHifz = <HifzWeek>[];
  int refreshes = 0;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  String get userId => 'u1';

  @override
  QuranProgress? cachedProgress() => progress;

  @override
  List<HifzWeek> cachedHifzWeeks() =>
      hifz.values.toList()..sort((a, b) => b.weekStart.compareTo(a.weekStart));

  @override
  Future<void> refresh() async {
    refreshes++;
    for (final w in serverHifz) {
      hifz[Dates.key(w.weekStart)] = w;
    }
  }

  @override
  Future<void> saveProgress(QuranProgress p) async {
    progress = p;
    savedProgress.add(p);
    _changes.add(null);
  }

  @override
  Future<void> saveHifzWeek(HifzWeek week) async {
    hifz[Dates.key(week.weekStart)] = week;
    savedHifz.add(week);
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}
