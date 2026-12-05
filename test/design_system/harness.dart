import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/theme/app_theme.dart';

/// Pumps [child] inside the real Daab theme (no network fonts), RTL by
/// default, optionally dark / with a text scale / with reduced motion.
Future<void> pumpDs(
  WidgetTester tester,
  Widget child, {
  bool dark = false,
  double textScale = 1,
  TextDirection direction = TextDirection.rtl,
  bool disableAnimations = false,
  Size size = const Size(400, 800),
  bool scroll = false,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    dsApp(
      child,
      dark: dark,
      textScale: textScale,
      direction: direction,
      disableAnimations: disableAnimations,
      scroll: scroll,
    ),
  );
}

Widget dsApp(
  Widget child, {
  bool dark = false,
  double textScale = 1,
  TextDirection direction = TextDirection.rtl,
  bool disableAnimations = false,
  bool scroll = false,
  Key? boundaryKey,
}) {
  final body = Padding(padding: const EdgeInsets.all(16), child: child);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: dark
        ? AppTheme.dark(googleFonts: false)
        : AppTheme.light(googleFonts: false),
    builder: (context, nav) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: Directionality(textDirection: direction, child: nav!),
    ),
    home: Scaffold(
      body: RepaintBoundary(
        key: boundaryKey,
        child: scroll
            ? SingleChildScrollView(child: body)
            : Align(alignment: Alignment.topCenter, child: body),
      ),
    ),
  );
}

/// Records every haptic sent to the platform channel.
List<String> recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add('${call.arguments}');
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return calls;
}
