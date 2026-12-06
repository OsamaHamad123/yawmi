import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design_system/design_system.dart';
import '../../l10n/strings_ar.dart';
import '../../voice/voice_input.dart';
import '../quick_log.dart';

/// Opens the (+) sheet. A tile closes the sheet, then hands its request to
/// [registry] with the *caller's* context (the shell), so a handler can open
/// its own sheet without stacking it on top of this one.
Future<void> showQuickLogSheet(BuildContext context, QuickLogRegistry registry) async {
  final request = await showModalBottomSheet<QuickLogRequest>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    // The keyboard of the one-line field must not cover the grid.
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: QuickLogSheet(
        preview: registry.entryPreview,
        askClaude: registry.entryFallback,
        voice: registry.voice,
      ),
    ),
  );
  if (request != null && context.mounted) await registry.open(context, request);
}

/// Placeholder grid (03-ux §4.3.5). Wave 3 owns what each tile opens via
/// [QuickLogRegistry.register]; this widget only picks the request.
class QuickLogSheet extends StatelessWidget {
  const QuickLogSheet({super.key, this.preview, this.askClaude = false, this.voice});

  final VoiceInput? voice;

  /// Describes a typed line; null hides the one-line field (no handler).
  final QuickLogPreview? preview;

  /// Lines [preview] can't read can still be sent (to Claude).
  final bool askClaude;

  static const tiles = <(QuickLogKind, IconData, String)>[
    (QuickLogKind.expense, Icons.payments_outlined, S.qlExpense),
    (QuickLogKind.prayer, Icons.mosque_outlined, S.qlPrayer),
    (QuickLogKind.quran, Icons.menu_book_outlined, S.qlQuran),
    (QuickLogKind.gym, Icons.fitness_center_outlined, S.qlGym),
    (QuickLogKind.focus, Icons.center_focus_strong_outlined, S.qlFocus),
    (QuickLogKind.english, Icons.record_voice_over_outlined, S.qlEnglish),
    (QuickLogKind.income, Icons.savings_outlined, S.qlIncome),
    (QuickLogKind.task, Icons.task_alt_outlined, S.qlTask),
    (QuickLogKind.sleep, Icons.bedtime_outlined, S.qlSleep),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Scrolls rather than overflowing on short/landscape screens or with
    // large text.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(S.quickLogTitle, style: theme.textTheme.titleLarge),
          ),
          if (preview case final describe?) ...[
            QuickEntryField(
              preview: describe,
              askClaude: askClaude,
              voice: voice,
              onSubmit: (text) =>
                  Navigator.of(context).pop(QuickLogRequest(QuickLogKind.entry, text: text)),
            ),
            const SizedBox(height: 12),
          ],
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            // Height follows the text scale: 28dp icon + gap + two label
            // lines, so large text no longer overflows the tiles.
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.textScalerOf(context).scale(10) > 15 ? 2 : 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 56 + MediaQuery.textScalerOf(context).scale(40),
            ),
            children: [
              for (final (kind, icon, label) in tiles)
                _Tile(
                  key: ValueKey('quick-log-${kind.slug}'),
                  icon: icon,
                  label: label,
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    Navigator.of(context).pop(QuickLogRequest(kind));
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: scheme.primary),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, maxLines: 2),
          ],
        ),
      ),
    );
  }
}

/// One-line entry on top of the (+) sheet: type "قهوة ٤٥", see what will
/// be saved (the preview chip, which is also a save button), Enter saves.
///
/// Voice: a mic button when [voice] is given; what you say fills the field
/// and, once you stop, goes through the same save (or Claude) path.
class QuickEntryField extends StatefulWidget {
  const QuickEntryField({
    super.key,
    required this.preview,
    required this.onSubmit,
    this.askClaude = false,
    this.voice,
  });

  final QuickLogPreview preview;
  final VoiceInput? voice;

  /// When true, a line [preview] can't read is offered to Claude (a chip,
  /// and Enter sends it) instead of only showing "not understood".
  final bool askClaude;
  final ValueChanged<String> onSubmit;

  @override
  State<QuickEntryField> createState() => _QuickEntryFieldState();
}

class _QuickEntryFieldState extends State<QuickEntryField> {
  final _controller = TextEditingController();
  String? _preview;
  bool _tried = false;
  bool _listening = false;

  @override
  void dispose() {
    if (_listening) unawaited(widget.voice?.stop());
    _controller.dispose();
    super.dispose();
  }

  void _changed(String text) => setState(() {
    _preview = widget.preview(text);
    _tried = false;
  });

  Future<void> _toggleVoice() async {
    final voice = widget.voice;
    if (voice == null) return;
    if (_listening) {
      await voice.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    setState(() => _listening = true);
    final ok = await voice.start(
      onText: (text, {required done}) {
        if (!mounted) return;
        _controller.text = text;
        _changed(text);
        if (done) {
          setState(() => _listening = false);
          // Said in full: save it like Enter (local parse, else Claude).
          if (text.trim().isNotEmpty) _submit();
        }
      },
    );
    if (!ok && mounted) {
      setState(() => _listening = false);
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(const SnackBar(content: Text(AiStrings.voiceUnavailable)));
    }
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (_preview == null && !widget.askClaude) {
      setState(() => _tried = true);
      return;
    }
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final preview = _preview;
    final offerClaude = preview == null && widget.askClaude && _controller.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: const ValueKey('quick-entry-field'),
          controller: _controller,
          onChanged: _changed,
          onSubmitted: (_) => _submit(),
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: _listening ? AiStrings.voiceListening : QuickEntryStrings.fieldLabel,
            hintText: QuickEntryStrings.fieldHint,
            suffixIcon: widget.voice == null
                ? null
                : DsIconButton(
                    key: const ValueKey('quick-entry-voice'),
                    icon: DsIcons.microphone,
                    semanticLabel: AiStrings.voice,
                    selected: _listening,
                    color: _listening ? ds.colors.primary : null,
                    onPressed: () => unawaited(_toggleVoice()),
                  ),
          ),
        ),
        if (offerClaude) ...[
          SizedBox(height: ds.space.x2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DsChip(
              key: const ValueKey('quick-entry-ask-claude'),
              label: QuickEntryStrings.askClaude,
              icon: DsIcons.sparkle,
              semanticLabel: QuickEntryStrings.askClaudeSemantics,
              onSelected: (_) => _submit(),
            ),
          ),
        ] else if (preview != null || _tried) ...[
          SizedBox(height: ds.space.x2),
          Semantics(
            liveRegion: true,
            child: preview != null
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DsChip(
                      key: const ValueKey('quick-entry-preview'),
                      label: preview,
                      icon: DsIcons.check,
                      selected: true,
                      semanticLabel: '${QuickEntryStrings.previewPrefix}$preview',
                      onSelected: (_) => _submit(),
                    ),
                  )
                : Text(
                    QuickEntryStrings.notUnderstood,
                    style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
                  ),
          ),
        ],
      ],
    );
  }
}
