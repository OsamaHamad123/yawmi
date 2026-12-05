import 'dart:async';

import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/weekly_log/domain/weekly_log_models.dart';
import 'package:yawmi/features/weekly_log/domain/weekly_log_repository.dart';

/// In-memory [WeeklyLogRepository]: what a check-in saved can be read back.
class FakeWeeklyLogRepository implements WeeklyLogRepository {
  final counters = <String, AreaCounterEntry>{};
  final wins = <WinEntry>[];
  final body = <String, BodyCheckin>{};
  int refreshes = 0;
  final _changes = StreamController<void>.broadcast();
  var _ids = 0;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  List<AreaCounterEntry> cachedCounters() => counters.values.toList();

  @override
  List<WinEntry> cachedWins() => [...wins];

  @override
  List<BodyCheckin> cachedBody() => body.values.toList();

  @override
  Future<void> refresh() async => refreshes++;

  @override
  Future<void> saveCounters(AreaCounterEntry entry) async {
    counters[entry.cacheKey] = entry;
    _changes.add(null);
  }

  @override
  Future<void> replaceWins(DateTime weekStart, List<String> texts) async {
    wins.removeWhere((w) => w.weekStart == weekStart);
    final kept = texts.map((t) => t.trim()).where((t) => t.isNotEmpty).take(3).toList();
    for (var i = 0; i < kept.length; i++) {
      wins.add(
        WinEntry(
          id: 'w${_ids++}',
          userId: 'u',
          weekStart: weekStart,
          text: kept[i],
          sort: i + 1,
          createdAt: DateTime.utc(2026),
        ),
      );
    }
    _changes.add(null);
  }

  @override
  Future<void> saveBody(BodyCheckin b) async {
    body[Dates.key(b.month)] = b;
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}
