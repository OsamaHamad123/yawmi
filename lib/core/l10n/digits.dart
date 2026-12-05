/// Arabic-Indic digits for everything the user reads.
///
/// Decision: we convert at the formatting edge (string builders and a few
/// widgets) instead of relying on the locale. `intl` already prints Arabic
/// digits for the `ar` locale (dates, prayer times), but plain interpolation
/// (`'$n'`) prints Latin ones, so the UI ended up mixing ٥:٠٤ with 120.
/// Storage, CSV export and text-field values stay Latin on purpose.
library;

const _latin = '0123456789';
const _eastern = '٠١٢٣٤٥٦٧٨٩';
final _decimalPoint = RegExp(r'(?<=\d)\.(?=\d)');

/// `"12.5%"` → `"١٢٫٥٪"`. Accepts any value; uses its `toString()`.
String arNum(Object value) {
  final s = value.toString().replaceAll(_decimalPoint, '٫');
  final out = StringBuffer();
  for (final rune in s.runes) {
    final c = String.fromCharCode(rune);
    final i = _latin.indexOf(c);
    out.write(switch (c) {
      _ when i >= 0 => _eastern[i],
      '%' => '٪',
      ',' => '٬',
      _ => c,
    });
  }
  return out.toString();
}
