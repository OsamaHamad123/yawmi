import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/design_system/tokens/tokens.dart';
import 'package:yawmi/core/theme/app_colors.dart';
import 'package:yawmi/core/theme/app_theme.dart';

/// WCAG 2.x contrast ratio.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

const _areaIds = [
  'religion',
  'health',
  'money',
  'discipline',
  'business',
  'english',
  'tech',
  'personality',
  'network',
  'content',
];

void main() {
  // googleFonts: false -> no network font loading in tests.
  final light = AppTheme.light(googleFonts: false);
  final dark = AppTheme.dark(googleFonts: false);

  group('themes', () {
    test('register every token extension', () {
      for (final theme in [light, dark]) {
        expect(theme.extension<YawmiColors>(), isNotNull);
        expect(theme.extension<YawmiSpacing>(), isNotNull);
        expect(theme.extension<YawmiRadii>(), isNotNull);
        expect(theme.extension<YawmiType>(), isNotNull);
        expect(theme.extension<YawmiElevation>(), isNotNull);
        expect(theme.extension<YawmiMotion>(), isNotNull);
      }
    });

    test('use the brand colors', () {
      expect(light.colorScheme.primary, const Color(0xFF3B3F9E));
      expect(light.scaffoldBackgroundColor, const Color(0xFFF6F4EF));
      expect(light.colorScheme.onSurface, const Color(0xFF14171F));
      expect(dark.colorScheme.primary, const Color(0xFFA9ADFF));
      expect(dark.scaffoldBackgroundColor, const Color(0xFF0F1117));
      expect(dark.colorScheme.surface, const Color(0xFF171A23));
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
    });

    test('keep amber off container fills (accent stays rare)', () {
      for (final theme in [light, dark]) {
        final c = theme.extension<YawmiColors>()!;
        expect(theme.colorScheme.secondary, c.accent);
        expect(theme.colorScheme.secondaryContainer, isNot(c.accent));
        expect(theme.colorScheme.primaryContainer, isNot(c.accent));
      }
    });

    test('use the brand fonts and radii', () {
      expect(light.textTheme.displayLarge?.fontFamily, YawmiFonts.display);
      expect(light.textTheme.bodyMedium?.fontFamily, YawmiFonts.ui);
      final card = light.cardTheme.shape! as RoundedRectangleBorder;
      expect(card.borderRadius, BorderRadius.circular(20));
    });
  });

  group('context.ds', () {
    testWidgets('resolves light and dark tokens from the theme', (
      tester,
    ) async {
      late YawmiTokens lightDs;
      late YawmiTokens darkDs;
      await tester.pumpWidget(
        MaterialApp(
          theme: light,
          home: Builder(
            builder: (context) {
              lightDs = context.ds;
              return Theme(
                data: dark,
                child: Builder(
                  builder: (context) {
                    darkDs = context.ds;
                    return const SizedBox();
                  },
                ),
              );
            },
          ),
        ),
      );
      expect(lightDs.colors, YawmiColors.light);
      expect(darkDs.colors, YawmiColors.dark);
      expect(lightDs.motion.fast, const Duration(milliseconds: 120));
      expect(lightDs.motion.base, const Duration(milliseconds: 200));
      expect(lightDs.motion.slow, const Duration(milliseconds: 320));
      expect(lightDs.radii.card, 20);
      expect(lightDs.space.minTouch, greaterThanOrEqualTo(48));
    });

    testWidgets('falls back to defaults without extensions', (tester) async {
      late YawmiTokens ds;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: Builder(
            builder: (context) {
              ds = context.ds;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(ds.colors, YawmiColors.dark);
    });

    testWidgets('reduced motion caps durations at the fast fade', (
      tester,
    ) async {
      late Duration resolved;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              resolved = YawmiMotion.standard.resolve(
                context,
                const Duration(milliseconds: 320),
              );
              return const SizedBox();
            },
          ),
        ),
      );
      expect(resolved, const Duration(milliseconds: 120));
    });
  });

  group('contrast (WCAG AA, computed from tokens)', () {
    const l = YawmiColors.light;
    const d = YawmiColors.dark;

    test('body text >= 4.5', () {
      expect(contrast(l.ink, l.bg), greaterThanOrEqualTo(4.5));
      expect(contrast(l.ink, l.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(l.inkMuted, l.bg), greaterThanOrEqualTo(4.5));
      expect(contrast(l.inkMuted, l.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(d.ink, d.bg), greaterThanOrEqualTo(4.5));
      expect(contrast(d.inkMuted, d.surface), greaterThanOrEqualTo(4.5));
    });

    test('primary >= 4.5 both ways', () {
      expect(contrast(l.primary, l.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(l.primary, l.bg), greaterThanOrEqualTo(4.5));
      expect(contrast(l.onPrimary, l.primary), greaterThanOrEqualTo(4.5));
      expect(contrast(d.primary, d.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(d.onPrimary, d.primary), greaterThanOrEqualTo(4.5));
    });

    test('ink on accent and semantic colors >= 4.5', () {
      for (final c in [l, d]) {
        expect(contrast(c.onAccent, c.accent), greaterThanOrEqualTo(4.5));
        expect(contrast(c.success, c.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(c.warning, c.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(c.error, c.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onError, c.error), greaterThanOrEqualTo(4.5));
      }
    });

    test('amber is never readable text on white (guard for the rule)', () {
      expect(contrast(l.accent, l.surface), lessThan(4.5));
    });

    test('all 10 area colors exist and are >= 3:1 on both cards', () {
      for (final id in _areaIds) {
        expect(l.areas.containsKey(id), isTrue, reason: id);
        expect(contrast(l.area(id), l.surface), greaterThanOrEqualTo(3));
        expect(contrast(d.area(id), d.surface), greaterThanOrEqualTo(3));
      }
      expect(l.areas.length, 10);
      expect(l.area('unknown'), l.primary);
    });
  });

  test('legacy AppColors map to the new palette', () {
    expect(AppColors.teal, Palette.indigo);
    expect(AppColors.coral, Palette.amber);
    expect(AppColors.sand, Palette.paper);
    expect(AppColors.fromHex('#2A9D6F'), Palette.areaReligion);
    expect(AppColors.fromHex(null), Palette.indigo);
  });

  test('numeric styles use tabular figures', () {
    final type = YawmiType.build(ink: Palette.ink, google: false);
    expect(
      type.numeralXl.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(
      type.numeric().fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  test('lerp between light and dark is total', () {
    final mid = YawmiColors.light.lerp(YawmiColors.dark, 0.5);
    expect(mid.areas.length, 10);
    expect(YawmiColors.light.lerp(YawmiColors.dark, 1).bg, Palette.night);
  });
}
