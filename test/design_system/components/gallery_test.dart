import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/design_system/gallery/gallery_page.dart';

Future<void> _pumpGallery(WidgetTester t, {required bool dark}) async {
  t.view
    ..physicalSize = const Size(400, 900)
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(home: GalleryPage(googleFonts: false, initialDark: dark)),
  );
}

void main() {
  for (final dark in [false, true]) {
    testWidgets('gallery renders every section (${dark ? 'dark' : 'light'})', (
      t,
    ) async {
      await _pumpGallery(t, dark: dark);
      final list = find.byType(Scrollable).first;
      for (final w in [
        DsPrayerStrip,
        DsStepper,
        DsNumericKeypad,
        DsOfflineBanner,
        DsErrorState,
      ]) {
        await t.scrollUntilVisible(find.byType(w), 300, scrollable: list);
        expect(find.byType(w), findsWidgets);
      }
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('theme toggle switches to dark', (t) async {
    await _pumpGallery(t, dark: false);
    await t.tap(find.bySemanticsLabel('الوضع الغامق'));
    await t.pump(const Duration(milliseconds: 500));
    final ctx = t.element(find.byType(DsSectionTitle).first);
    expect(Theme.of(ctx).brightness, Brightness.dark);
  });
}
