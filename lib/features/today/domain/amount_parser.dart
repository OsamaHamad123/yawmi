/// Parses what the user typed in the amount field.
///
/// Why not just `double.tryParse`? An Arabic keyboard types Eastern Arabic
/// digits (٥٠) and the Arabic decimal separator (٫), which Dart can't parse.
double? parseAmount(String input) {
  const eastern = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final buffer = StringBuffer();
  for (final ch in input.trim().split('')) {
    final e = eastern.indexOf(ch);
    final p = persian.indexOf(ch);
    if (e >= 0) {
      buffer.write(e);
    } else if (p >= 0) {
      buffer.write(p);
    } else if (ch == '٫' || ch == ',') {
      buffer.write('.');
    } else if (ch != '٬' && ch != ' ') {
      buffer.write(ch);
    }
  }
  final value = double.tryParse(buffer.toString());
  if (value == null || value.isNaN || value.isInfinite || value <= 0) return null;
  // The column is numeric(12,2): keep two decimals.
  return (value * 100).roundToDouble() / 100;
}
