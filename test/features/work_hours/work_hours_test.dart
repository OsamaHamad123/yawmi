import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/work_hours/domain/work_client.dart';
import 'package:yawmi/features/work_hours/domain/work_hours_repository.dart';
import 'package:yawmi/features/work_hours/domain/work_session.dart';
import 'package:yawmi/features/work_hours/domain/work_summary.dart';
import 'package:yawmi/features/work_hours/presentation/widgets/work_strip.dart';
import 'package:yawmi/features/work_hours/presentation/work_cubit.dart';

import '../today/today_test_harness.dart';

class _FakeRepo implements WorkHoursRepository {
  final clients = <String, WorkClient>{};
  final sessions = <String, WorkSession>{};
  final _changes = StreamController<void>.broadcast();

  @override
  String get userId => 'u';

  @override
  Stream<void> get changes => _changes.stream;

  @override
  List<WorkClient> cachedClients() => clients.values.toList();

  @override
  List<WorkSession> cachedSessions() =>
      sessions.values.toList()..sort((a, b) => b.date.compareTo(a.date));

  @override
  Future<void> refresh() async {}

  @override
  Future<void> saveClient(WorkClient client) async => clients[client.id] = client;

  @override
  Future<void> saveSession(WorkSession session) async => sessions[session.id] = session;

  @override
  Future<void> deleteSession(String id) async => sessions.remove(id);
}

class _FakeTimer implements WorkTimerStore {
  ({String clientId, DateTime startedAt})? value;

  @override
  ({String clientId, DateTime startedAt})? read() => value;

  @override
  Future<void> start(String clientId, DateTime at) async =>
      value = (clientId: clientId, startedAt: at);

  @override
  Future<void> clear() async => value = null;
}

WorkClient _client(
  String id, {
  double? rate,
  Currency currency = Currency.usd,
  bool active = true,
}) => WorkClient(
  id: id,
  userId: 'u',
  name: 'Client $id',
  hourlyRate: rate,
  currency: currency,
  active: active,
  createdAt: DateTime(2026, 12),
);

WorkSession _session(String client, int minutes, DateTime date, {bool billed = false}) =>
    WorkSession(
      id: '$client-$minutes-${date.day}',
      userId: 'u',
      clientId: client,
      date: date,
      minutes: minutes,
      billedAt: billed ? DateTime(2026, 12, 2) : null,
      createdAt: date,
    );

void main() {
  final dec6 = DateTime(2026, 12, 6);

  group('WorkSummary', () {
    test('owed per client counts only unbilled hours; inactive clients are left out', () {
      final b = WorkSummary.balances(
        [_client('a', rate: 20), _client('b'), _client('c', rate: 5, active: false)],
        [
          _session('a', 90, dec6),
          _session('a', 60, dec6, billed: true),
          _session('b', 30, dec6),
          _session('c', 60, dec6),
        ],
      );
      expect(b.map((x) => x.unbilledMinutes), [90, 30]);
      expect(b.first.owed, 30);
      expect(b.last.owed, isNull); // no rate
    });

    test('owedUsd converts EGP with the rate; no rate counts 0', () {
      final b = WorkSummary.balances(
        [_client('a', rate: 10), _client('e', rate: 500, currency: Currency.egp)],
        [_session('a', 60, dec6), _session('e', 120, dec6)],
      );
      expect(WorkSummary.owedUsd(b, 50), 30); // 10 + 1000/50
      expect(WorkSummary.owedUsd(b, 0), 10);
    });

    test('timer minutes clamp to 1..1440', () {
      final t = DateTime(2026, 12, 6, 10);
      expect(WorkSummary.timerMinutes(t, t), 1);
      expect(WorkSummary.timerMinutes(t, t.add(const Duration(minutes: 95))), 95);
      expect(WorkSummary.timerMinutes(t, t.add(const Duration(days: 2))), 1440);
    });

    test('unloggedClient: the first active client, unless hours or a timer exist', () {
      final clients = [_client('x', active: false), _client('a')];
      expect(WorkSummary.unloggedClient(clients, const [], day: dec6), 'Client a');
      expect(WorkSummary.unloggedClient(clients, [_session('a', 30, dec6)], day: dec6), isNull);
      expect(WorkSummary.unloggedClient(clients, const [], day: dec6, timerRunning: true), isNull);
      expect(WorkSummary.unloggedClient(const [], const [], day: dec6), isNull);
    });
  });

  group('WorkCubit', () {
    late _FakeRepo repo;
    late _FakeTimer timer;
    late DateTime now;
    late List<DateTime> logged;
    late WorkCubit cubit;

    setUp(() async {
      repo = _FakeRepo()..clients['a'] = _client('a', rate: 20);
      timer = _FakeTimer();
      now = DateTime(2026, 12, 6, 23, 30);
      logged = [];
      cubit = WorkCubit(repo, timer, now: () => now, onLogged: (d) async => logged.add(d));
      await cubit.load();
    });

    tearDown(() => cubit.close());

    test('start → stop saves the minutes on the day the timer started', () async {
      await cubit.start('a');
      expect(cubit.state.running, isTrue);
      now = now.add(const Duration(hours: 2)); // past midnight
      final s = await cubit.stop();
      expect(s!.minutes, 120);
      expect(s.date, dec6);
      expect(cubit.state.running, isFalse);
      expect(cubit.state.minutesOn(dec6), 120);
      expect(logged.last, dec6); // the 21:30 nudge is rebuilt
    });

    test('markBilled clears what is owed; delete removes a session', () async {
      await cubit.addSession(clientId: 'a', minutes: 60, date: dec6);
      final extra = await cubit.addSession(clientId: 'a', minutes: 30, date: dec6);
      expect(cubit.state.balances.single.owed, 30);
      await cubit.deleteSession(extra.id);
      expect(cubit.state.balances.single.unbilledMinutes, 60);
      await cubit.markBilled('a');
      expect(cubit.state.balances.single.unbilledMinutes, 0);
      expect(cubit.state.minutesOn(dec6), 60); // the hours stay in history
    });

    test('saveClient adds and edits; archive hides it and stops its timer', () async {
      final b = await cubit.saveClient(name: '  New  ', hourlyRate: 15);
      expect(b.name, 'New');
      expect(cubit.state.clients, hasLength(2));
      await cubit.saveClient(id: b.id, name: 'Renamed', hourlyRate: 18);
      expect(cubit.state.clientById(b.id)!.hourlyRate, 18);
      await cubit.start(b.id);
      await cubit.archiveClient(b.id);
      expect(cubit.state.clients.map((c) => c.id), ['a']);
      expect(cubit.state.running, isFalse);
    });
  });

  group('WorkStrip', () {
    testWidgets('no client: play asks for one, then the timer runs; + adds outreach', (
      tester,
    ) async {
      final repo = _FakeRepo();
      final timer = _FakeTimer();
      final cubit = WorkCubit(repo, timer, now: () => DateTime(2026, 12, 6, 10));
      addTearDown(cubit.close);
      await cubit.load();
      var outreach = 0;
      await tester.pumpWidget(
        todayApp(
          Scaffold(
            body: BlocProvider.value(
              value: cubit,
              child: StatefulBuilder(
                builder: (context, setState) => WorkStrip(
                  date: dec6,
                  live: true,
                  outreach: outreach,
                  outreachTarget: 3,
                  onOutreachAdd: () => setState(() => outreach++),
                  onOutreachRemove: () => setState(() => outreach--),
                  now: () => DateTime(2026, 12, 6, 10, 45),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('٠/٣'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('work-outreach-plus')));
      await tester.pump();
      expect(find.text('١/٣'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('work-timer')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('work-client-name')), 'Acme');
      await tester.tap(find.byKey(const ValueKey('work-client-save')));
      await tester.pumpAndSettle();
      expect(cubit.state.running, isTrue);
      expect(find.textContaining('شغّال على Acme'), findsOneWidget);
      await tester.pumpWidget(const SizedBox()); // stop the 20s tick
    });
  });
}
