import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/work_hours/domain/work_client.dart';
import 'package:yawmi/features/work_hours/domain/work_hours_repository.dart';
import 'package:yawmi/features/work_hours/domain/work_session.dart';
import 'package:yawmi/features/work_hours/domain/work_summary.dart';
import 'package:yawmi/features/work_hours/domain/work_timer_actions.dart';
import 'package:yawmi/features/work_hours/domain/work_timer_notifier.dart';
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

class _FakeNotifier implements WorkTimerNotifier {
  final calls = <String>[];

  @override
  Future<void> showRunning({required String client, required DateTime startedAt}) async =>
      calls.add('running:$client');

  @override
  Future<void> clear() async => calls.add('clear');

  @override
  Future<void> showPaused({required String client, required int minutes}) async =>
      calls.add('paused:$minutes');

  @override
  Future<void> showSaved(int minutes, {bool capped = false}) async =>
      calls.add('saved:$minutes${capped ? ':capped' : ''}');
}

class _FakeTimer implements WorkTimerStore {
  ({String clientId, DateTime startedAt})? value;

  @override
  ({String clientId, DateTime startedAt})? read() => value;

  @override
  Future<void> start(String clientId, DateTime at) async =>
      value = (clientId: clientId, startedAt: at);

  DateTime? stopped;
  DateTime? pausedSince;

  @override
  DateTime? pausedAt() => pausedSince;

  @override
  Future<void> pause(DateTime at) async => pausedSince ??= at;

  @override
  Future<void> resume(DateTime at) async {
    final v = value;
    final p = pausedSince;
    if (v == null || p == null) return;
    value = (clientId: v.clientId, startedAt: v.startedAt.add(at.difference(p)));
    pausedSince = null;
  }

  @override
  DateTime? stoppedAt() => stopped;

  @override
  Future<void> markStopped(DateTime at) async => stopped = at;

  @override
  Future<void> clear() async {
    value = null;
    stopped = null;
    pausedSince = null;
  }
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
      expect(WorkSummary.timerMinutes(t, t.add(const Duration(days: 2))), 480); // the 8h cap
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

  group('WorkTimerActions (notification)', () {
    late _FakeRepo repo;
    late _FakeTimer timer;
    late _FakeNotifier notifier;
    late DateTime now;
    late WorkTimerActions actions;

    setUp(() {
      repo = _FakeRepo()..clients['a'] = _client('a', rate: 20);
      timer = _FakeTimer();
      notifier = _FakeNotifier();
      now = DateTime(2026, 12, 6, 10);
      actions = WorkTimerActions(repo, timer, notifier: notifier, now: () => now);
    });

    test('start shows the ongoing notification; stop clears it', () async {
      await actions.start('a');
      expect(notifier.calls, ['running:${repo.clients['a']!.name}']);
      now = now.add(const Duration(minutes: 45));
      await actions.stop();
      expect(notifier.calls.last, 'clear');
      expect(repo.sessions.values.single.minutes, 45);
    });

    test('stop from the notification (app running) confirms the saved time', () async {
      await actions.start('a');
      await actions.stop(at: now.add(const Duration(minutes: 80)), confirm: true);
      expect(notifier.calls.last, 'saved:80');
      expect(timer.read(), isNull);
    });

    test('settle: a stop pressed while the app was closed becomes its session', () async {
      await timer.start('a', DateTime(2026, 12, 6, 23));
      await timer.markStopped(DateTime(2026, 12, 7, 1, 30));
      now = DateTime(2026, 12, 7, 9); // the app opens the next morning
      await actions.settle();
      final s = repo.sessions.values.single;
      expect(s.minutes, 150); // up to the stop, not to "now"
      expect(s.date, dec6);
      expect(timer.read(), isNull);
      expect(timer.stoppedAt(), isNull);
    });

    test('a break leaves its time out; a stop during a break ends at the break', () async {
      await actions.start('a');
      now = now.add(const Duration(minutes: 30));
      await actions.pause();
      expect(notifier.calls.last, 'paused:30');
      now = now.add(const Duration(minutes: 20)); // the break
      await actions.resume();
      expect(notifier.calls.last, startsWith('running:'));
      now = now.add(const Duration(minutes: 10));
      await actions.pause();
      now = now.add(const Duration(hours: 1)); // stopped while on the break
      final s = await actions.stop(confirm: true);
      expect(s!.minutes, 40);
      expect(notifier.calls.last, 'saved:40');
    });

    test('a forgotten timer saves the 8-hour cap and says so', () async {
      await actions.start('a');
      final s = await actions.stop(at: now.add(const Duration(hours: 14)), confirm: true);
      expect(s!.minutes, 480);
      expect(notifier.calls.last, 'saved:480:capped');
    });

    test('settle: a timer still running gets its notification back', () async {
      await timer.start('a', now);
      await actions.settle();
      expect(notifier.calls, ['running:${repo.clients['a']!.name}']);
      expect(repo.sessions, isEmpty);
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
