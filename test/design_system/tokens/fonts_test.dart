import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/design_system/tokens/tokens.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/core/theme/font_licenses.dart';

/// The brand fonts are bundled assets. Real glyphs can't be checked in a
/// widget test (it renders with the test font), so this guards the wiring:
/// pubspec declares every weight the type scale asks for, under the exact
/// family names the theme uses.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Map<String, Set<int>>> manifestWeights() async {
    final raw = await rootBundle.loadString('FontManifest.json');
    final families = jsonDecode(raw) as List<dynamic>;
    return {
      for (final f in families.cast<Map<String, dynamic>>())
        f['family'] as String: {
          for (final font in (f['fonts'] as List).cast<Map<String, dynamic>>())
            (font['weight'] as int?) ?? 400,
        },
    };
  }

  test('pubspec bundles every weight the theme uses', () async {
    final bundled = await manifestWeights();
    final theme = AppTheme.light();
    final type = theme.extension<YawmiType>()!;
    final styles = [
      type.numeralXl,
      type.display,
      type.headline,
      type.title,
      type.bodyL,
      type.body,
      type.label,
      type.caption,
      ...[
        theme.textTheme.displayLarge,
        theme.textTheme.displayMedium,
        theme.textTheme.displaySmall,
        theme.textTheme.headlineLarge,
        theme.textTheme.headlineMedium,
        theme.textTheme.headlineSmall,
        theme.textTheme.titleLarge,
        theme.textTheme.titleMedium,
        theme.textTheme.titleSmall,
        theme.textTheme.bodyLarge,
        theme.textTheme.bodyMedium,
        theme.textTheme.bodySmall,
        theme.textTheme.labelLarge,
        theme.textTheme.labelMedium,
        theme.textTheme.labelSmall,
      ].nonNulls,
    ];
    for (final s in styles) {
      expect(
        [YawmiFonts.display, YawmiFonts.ui],
        contains(s.fontFamily),
        reason: '$s',
      );
      final weight = (s.fontWeight ?? FontWeight.w400).value;
      expect(
        bundled[s.fontFamily],
        contains(weight),
        reason: '${s.fontFamily} $weight is not bundled',
      );
    }
  });

  test('headings use Alexandria, UI text uses IBM Plex Sans Arabic', () {
    final t = AppTheme.light().textTheme;
    expect(t.displayLarge!.fontFamily, 'Alexandria');
    expect(t.headlineMedium!.fontFamily, 'Alexandria');
    expect(t.bodyMedium!.fontFamily, 'IBM Plex Sans Arabic');
    expect(t.labelLarge!.fontFamily, 'IBM Plex Sans Arabic');
  });

  test('OFL license texts are bundled and registered', () async {
    registerFontLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    final packages = entries.expand((e) => e.packages).toSet();
    expect(packages, containsAll(['Alexandria', 'IBM Plex Sans Arabic']));
    final text = entries
        .where((e) => e.packages.contains('Alexandria'))
        .expand((e) => e.paragraphs)
        .map((p) => p.text)
        .join('\n');
    expect(text, contains('SIL Open Font License'));
  });
}
