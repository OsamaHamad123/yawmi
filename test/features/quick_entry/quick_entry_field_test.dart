import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/router/quick_log.dart';
import 'package:yawmi/core/router/shell/quick_log_sheet.dart';
import 'package:yawmi/features/quick_entry/presentation/quick_entry_actions.dart';

import '../today/today_test_harness.dart';

void main() {
  testWidgets('typing shows what will be saved; Enter submits it', (tester) async {
    QuickLogRequest? popped;
    await tester.pumpWidget(
      todayApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              popped = await showModalBottomSheet<QuickLogRequest>(
                context: context,
                isScrollControlled: true,
                builder: (_) => const QuickLogSheet(preview: describeQuickEntry),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('quick-entry-field')), 'قهوة ٤٥');
    await tester.pump();
    final chip = find.byKey(const ValueKey('quick-entry-preview'));
    expect(chip, findsOneWidget);
    expect(
      find.descendant(of: chip, matching: find.textContaining(TodayStrings.categoryCoffee)),
      findsOneWidget,
    );

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(popped, const QuickLogRequest(QuickLogKind.entry, text: 'قهوة ٤٥'));
  });

  testWidgets('a line it cannot read says how to write one', (tester) async {
    await tester.pumpWidget(
      todayApp(const Scaffold(body: QuickLogSheet(preview: describeQuickEntry))),
    );
    await tester.enterText(find.byKey(const ValueKey('quick-entry-field')), 'hello');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text(QuickEntryStrings.notUnderstood), findsOneWidget);
  });

  testWidgets('with Claude available, an unread line offers it and Enter sends it', (tester) async {
    String? sent;
    await tester.pumpWidget(
      todayApp(
        Scaffold(
          body: QuickEntryField(
            preview: describeQuickEntry,
            askClaude: true,
            onSubmit: (t) => sent = t,
          ),
        ),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('quick-entry-field')), 'تغديت بمية وعشرين');
    await tester.pump();
    expect(find.byKey(const ValueKey('quick-entry-ask-claude')), findsOneWidget);
    expect(find.text(QuickEntryStrings.notUnderstood), findsNothing);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(sent, 'تغديت بمية وعشرين');
  });

  test('preview lines', () {
    expect(describeQuickEntry('٥ صفحات'), QuickEntryStrings.quran(5));
    expect(describeQuickEntry('صحيت ٦:٣٠'), QuickEntryStrings.wakeAt('٦:٣٠ ص'));
    expect(describeQuickEntry('صليت العصر'), QuickEntryStrings.prayed(TodayStrings.asr));
    expect(describeQuickEntry('جيم'), QuickEntryStrings.gym);
    expect(describeQuickEntry('blah'), isNull);
  });
}
