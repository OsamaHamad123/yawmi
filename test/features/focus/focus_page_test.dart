import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/focus/presentation/focus_page.dart';
import 'package:yawmi/features/focus/presentation/focus_state.dart';

import '../today/today_test_harness.dart' show setPhone;
import 'focus_test_fakes.dart';

Widget _app(Widget home, {bool dark = false}) => MaterialApp(
  theme: dark ? AppTheme.dark() : AppTheme.light(),
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: home,
);

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'setup → start → note a distraction → done shows the list (dark: $dark)',
      (tester) async {
        setPhone(tester, const Size(360, 800));
        final f = FocusFixture();
        final cubit = f.build();
        await tester.pumpWidget(_app(FocusPage(cubit: cubit), dark: dark));
        await tester.pump();

        // Week 5 of the plan: 50 minutes.
        expect(find.text(FocusStrings.minutes(50)), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('focus-goal')),
          'login screen',
        );
        await tester.tap(find.byKey(const ValueKey('focus-start')));
        await tester.pump();
        expect(cubit.state.phase, FocusPhase.running);
        expect(
          find.text(FocusStrings.countdown(const Duration(minutes: 50))),
          findsOneWidget,
        );
        expect(find.text('login screen'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('focus-distraction')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('focus-distraction-input')),
          'call the bank',
        );
        await tester.tap(find.byKey(const ValueKey('focus-distraction-save')));
        await tester.pumpAndSettle();
        expect(
          cubit.state.phase,
          FocusPhase.running,
          reason: 'back to the timer',
        );
        expect(find.text(FocusStrings.distractionSaved), findsOneWidget);

        f.advance(const Duration(minutes: 50));
        await tester.runAsync(cubit.tick);
        await tester.pumpAndSettle();
        expect(find.text(FocusStrings.doneTitle), findsOneWidget);
        expect(find.text(FocusStrings.doneBody(1)), findsOneWidget);
        expect(find.text('• call the bank'), findsOneWidget);

        await tester.runAsync(cubit.close);
      },
    );
  }
}
