import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/design_system/tokens/yawmi_colors.dart';

/// WCAG 2.1 contrast ratio between two opaque colors.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

/// Guards the palette against a re-brand that quietly breaks contrast
/// (UX audit 2026-12-06): text >= 4.5:1 (1.4.3), meaningful UI marks such
/// as the "now" dot and state borders >= 3:1 (1.4.11), on both the screen
/// background and cards, in light and dark.
void main() {
  for (final (name, c) in [('light', YawmiColors.light), ('dark', YawmiColors.dark)]) {
    group('$name palette', () {
      final backgrounds = {'bg': c.bg, 'surface': c.surface};

      void expectRatio(String what, Color fg, double min) {
        for (final MapEntry(key: bgName, value: bg) in backgrounds.entries) {
          final r = contrast(fg, bg);
          expect(
            r,
            greaterThanOrEqualTo(min),
            reason: '$what on $bgName is ${r.toStringAsFixed(2)}',
          );
        }
      }

      test('text is >= 4.5:1', () {
        expectRatio('ink', c.ink, 4.5);
        expectRatio('inkMuted', c.inkMuted, 4.5);
        expectRatio('primary', c.primary, 4.5);
        expectRatio('success', c.success, 4.5);
        expectRatio('error', c.error, 4.5);
      });

      test('meaningful marks are >= 3:1', () {
        expectRatio('accentStroke', c.accentStroke, 3);
        expectRatio('prayerNext', c.prayerNext, 3);
        expectRatio('outlineStrong', c.outlineStrong, 3);
        expectRatio('warning', c.warning, 3);
      });

      test('warning is not the accent (amber means "now" only)', () {
        expect(c.warning, isNot(c.accent));
        expect(c.warning, isNot(c.accentStroke));
      });

      test('area colors are >= 3:1 (dots, bars, icons; never text)', () {
        for (final MapEntry(key: id, value: color) in c.areas.entries) {
          expectRatio('area $id', color, 3);
        }
      });

      test('text on filled buttons is >= 4.5:1', () {
        expect(contrast(c.onPrimary, c.primary), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onAccent, c.accent), greaterThanOrEqualTo(4.5));
      });
    });
  }
}
