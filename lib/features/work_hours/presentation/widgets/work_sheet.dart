import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../../../core/utils/dates.dart';
import '../../../money/presentation/widgets/limits_sheet.dart' show parseLimit;
import '../../../money/presentation/widgets/money_format.dart';
import '../../domain/work_client.dart';
import '../work_cubit.dart';

/// The client to start the timer for: none yet → add one; one → it;
/// several → ask. Null = cancelled.
Future<String?> pickClient(BuildContext context, WorkCubit cubit) async {
  final clients = cubit.state.clients;
  if (clients.isEmpty) return (await editClient(context, cubit))?.id;
  if (clients.length == 1) return clients.single.id;
  return showDsSheet<String>(
    context: context,
    title: WorkStrings.pickClient,
    builder: (sheet) => Wrap(
      spacing: sheet.ds.space.x2,
      runSpacing: sheet.ds.space.x2,
      children: [
        for (final c in clients)
          DsChip(
            key: ValueKey('work-pick-${c.id}'),
            label: c.name,
            large: true,
            onSelected: (_) => Navigator.of(sheet).pop(c.id),
          ),
      ],
    ),
  );
}

/// Add (no [client]) or edit a client: name, optional hourly rate.
Future<WorkClient?> editClient(BuildContext context, WorkCubit cubit, {WorkClient? client}) async {
  final result = await showDsSheet<_ClientDraft>(
    context: context,
    title: client == null ? WorkStrings.addClient : WorkStrings.editClient,
    builder: (_) => _ClientForm(client: client),
  );
  if (result == null) return null;
  if (result.archive && client != null) {
    await cubit.archiveClient(client.id);
    return null;
  }
  return cubit.saveClient(
    id: client?.id,
    name: result.name,
    hourlyRate: result.rate,
    currency: result.currency,
  );
}

/// Clients with their unbilled hours, manual entry, recent sessions.
Future<void> showWorkSheet(BuildContext context, WorkCubit cubit) => showDsSheet<void>(
  context: context,
  title: WorkStrings.title,
  builder: (_) => BlocProvider.value(value: cubit, child: const _WorkSheetBody()),
);

class _WorkSheetBody extends StatelessWidget {
  const _WorkSheetBody();

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return BlocBuilder<WorkCubit, WorkState>(
      builder: (context, s) {
        final cubit = context.read<WorkCubit>();
        final recent = s.sessions.take(5).toList();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final b in s.balances)
              DsListRow(
                key: ValueKey('work-client-${b.client.id}'),
                leadingIcon: DsIcons.briefcase,
                title: b.client.name,
                subtitle: WorkStrings.owedLine(
                  WorkStrings.hm(b.unbilledMinutes),
                  b.owed == null ? null : MoneyFormat.amount(b.owed!, b.currency),
                ),
                trailing: b.unbilledMinutes == 0
                    ? null
                    : DsButton(
                        key: ValueKey('work-billed-${b.client.id}'),
                        label: WorkStrings.billed,
                        size: DsButtonSize.small,
                        variant: DsButtonVariant.secondary,
                        onPressed: () async {
                          await cubit.markBilled(b.client.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.maybeOf(context)
                              ?.showSnackBar(const SnackBar(content: Text(WorkStrings.billedDone)));
                        },
                      ),
                onTap: () => unawaited(editClient(context, cubit, client: b.client)),
              ),
            DsListRow(
              key: const ValueKey('work-add-client'),
              leadingIcon: DsIcons.plus,
              title: WorkStrings.addClient,
              onTap: () => unawaited(editClient(context, cubit)),
            ),
            if (s.clients.isNotEmpty)
              DsListRow(
                key: const ValueKey('work-add-hours'),
                leadingIcon: DsIcons.clock,
                title: WorkStrings.addHours,
                onTap: () => unawaited(_addHours(context, cubit)),
              ),
            if (recent.isNotEmpty) ...[
              SizedBox(height: ds.space.x3),
              const DsSectionTitle(WorkStrings.recent),
              for (final r in recent)
                DsListRow(
                  key: ValueKey('work-session-${r.id}'),
                  deleteKey: ValueKey('work-session-delete-${r.id}'),
                  title: WorkStrings.sessionLine(s.clientById(r.clientId)?.name ?? '—', r.minutes),
                  subtitle: WorkStrings.sessionDate(r.date),
                  trailingText: r.billed ? WorkStrings.billed : null,
                  deleteLabel: WorkStrings.deleteSession,
                  onDelete: () => unawaited(cubit.deleteSession(r.id)),
                ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _addHours(BuildContext context, WorkCubit cubit) async {
    final draft = await showDsSheet<_HoursDraft>(
      context: context,
      title: WorkStrings.addHours,
      builder: (_) => _HoursForm(clients: cubit.state.clients),
    );
    if (draft == null) return;
    await cubit.addSession(clientId: draft.clientId, minutes: draft.minutes, date: draft.date);
  }
}

class _ClientDraft {
  const _ClientDraft(this.name, this.rate, this.currency, {this.archive = false});

  final String name;
  final double? rate;
  final Currency currency;
  final bool archive;
}

class _ClientForm extends StatefulWidget {
  const _ClientForm({this.client});

  final WorkClient? client;

  @override
  State<_ClientForm> createState() => _ClientFormState();
}

class _ClientFormState extends State<_ClientForm> {
  late final _name = TextEditingController(text: widget.client?.name ?? '');
  late final _rate = TextEditingController(
    text: widget.client?.hourlyRate == null ? '' : MoneyFormat.number(widget.client!.hourlyRate!),
  );
  late Currency _currency = widget.client?.currency ?? Currency.usd;

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(
      _ClientDraft(
        name.length > 40 ? name.substring(0, 40) : name,
        parseLimit(_rate.text),
        _currency,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('work-client-name'),
          controller: _name,
          autofocus: widget.client == null,
          maxLength: 40,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: WorkStrings.clientName, counterText: ''),
        ),
        SizedBox(height: ds.space.x3),
        TextField(
          key: const ValueKey('work-client-rate'),
          controller: _rate,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩.,]'))],
          decoration: const InputDecoration(labelText: WorkStrings.hourlyRate),
        ),
        SizedBox(height: ds.space.x3),
        Wrap(
          spacing: ds.space.x2,
          children: [
            for (final cur in Currency.values)
              DsChip(
                label: cur == Currency.usd ? S.usd : S.egp,
                selected: _currency == cur,
                onSelected: (_) => setState(() => _currency = cur),
              ),
          ],
        ),
        SizedBox(height: ds.space.x4),
        DsButton(
          key: const ValueKey('work-client-save'),
          label: WorkStrings.save,
          expand: true,
          onPressed: _save,
        ),
        if (widget.client != null)
          DsButton(
            key: const ValueKey('work-client-archive'),
            label: WorkStrings.archive,
            variant: DsButtonVariant.ghost,
            expand: true,
            onPressed: () =>
                Navigator.of(context)
                    .pop(_ClientDraft(widget.client!.name, null, _currency, archive: true)),
          ),
      ],
    );
  }
}

class _HoursDraft {
  const _HoursDraft(this.clientId, this.minutes, this.date);

  final String clientId;
  final int minutes;
  final DateTime date;
}

class _HoursForm extends StatefulWidget {
  const _HoursForm({required this.clients});

  final List<WorkClient> clients;

  @override
  State<_HoursForm> createState() => _HoursFormState();
}

class _HoursFormState extends State<_HoursForm> {
  static const _choices = [30, 60, 90, 120, 180, 240];

  late String _client = widget.clients.first.id;
  int _minutes = 60;
  bool _yesterday = false;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final today = Dates.logicalDate(DateTime.now());
    Widget label(String text) => Padding(
      padding: EdgeInsets.only(bottom: ds.space.x2, top: ds.space.x3),
      child: Text(text, style: ds.type.label),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.clients.length > 1) ...[
          label(WorkStrings.which),
          Wrap(
            spacing: ds.space.x2,
            runSpacing: ds.space.x2,
            children: [
              for (final c in widget.clients)
                DsChip(
                  label: c.name,
                  selected: _client == c.id,
                  onSelected: (_) => setState(() => _client = c.id),
                ),
            ],
          ),
        ],
        label(WorkStrings.howLong),
        Wrap(
          spacing: ds.space.x2,
          runSpacing: ds.space.x2,
          children: [
            for (final m in _choices)
              DsChip(
                key: ValueKey('work-hours-$m'),
                label: WorkStrings.hm(m),
                selected: _minutes == m,
                onSelected: (_) => setState(() => _minutes = m),
              ),
          ],
        ),
        label(WorkStrings.whenDay),
        Wrap(
          spacing: ds.space.x2,
          children: [
            DsChip(
              label: WorkStrings.todayChip,
              selected: !_yesterday,
              onSelected: (_) => setState(() => _yesterday = false),
            ),
            DsChip(
              label: WorkStrings.yesterdayChip,
              selected: _yesterday,
              onSelected: (_) => setState(() => _yesterday = true),
            ),
          ],
        ),
        SizedBox(height: ds.space.x4),
        DsButton(
          key: const ValueKey('work-hours-save'),
          label: WorkStrings.save,
          expand: true,
          onPressed: () => Navigator.of(context)
              .pop(_HoursDraft(_client, _minutes, _yesterday ? Dates.addDays(today, -1) : today)),
        ),
      ],
    );
  }
}
