import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_design_system.dart' as guard;

void main() {
  const path = 'lib/features/x/presentation/x.dart';

  test('flags phosphor imports and raw colors', () {
    const src = '''
import 'package:phosphor_flutter/phosphor_flutter.dart';
final a = Color(0xFF112233);
final b = Colors.red;
''';
    expect(guard.violations(path, src), hasLength(3));
  });

  test('ignores comments, strings after //, and allowed lines', () {
    const src = '''
// Never use Colors.red here.
/// Color(0xFF000000) in docs is fine.
final c = ds.colors.primary; // not Colors.red
final d = Colors.transparent; // ds-allow: hit-test only
final url = 'https://example.com'; final e = ds.colors.ink;
''';
    expect(guard.violations(path, src), isEmpty);
  });

  test('flags raw-number gaps / insets and GestureDetector', () {
    const src = '''
const a = SizedBox(height: 12);
final b = EdgeInsets.all(24);
final c = EdgeInsetsDirectional.fromSTEB(ds.space.x4, 6, 0, 0);
final d = GestureDetector(onTap: f);
''';
    expect(guard.violations(path, src), hasLength(4));
  });

  test('tokens, sizes with a child, zero and math on tokens pass', () {
    const src = '''
final a = SizedBox(height: ds.space.x3);
const b = SizedBox(width: 64, child: Text('x'));
final c = EdgeInsetsDirectional.fromSTEB(0, ds.space.x4, 0, ds.space.x2);
final d = EdgeInsetsDirectional.only(top: ds.space.x1 / 2);
const e = EdgeInsets.zero;
const f = DsGap(DsSpace.x4);
''';
    expect(guard.violations(path, src), isEmpty);
  });

  test('the allowlist waives spacing / gesture rules per file, never colors', () {
    const src = '''
const a = SizedBox(height: 12);
final b = GestureDetector(onTap: f);
final c = Colors.red;
''';
    final waived = guard.parseAllowlist('''
# comment
$path raw-spacing  # legacy
$path gesture-detector
''')[path]!;
    expect(guard.violations(path, src, waived: waived), hasLength(1));
    expect(() => guard.parseAllowlist('$path raw-color'), throwsFormatException);
  });

  test('only presentation files of features are checked', () {
    expect(guard.isScreenFile('lib/features/today/presentation/a.dart'), isTrue);
    expect(guard.isScreenFile(r'lib\features\today\presentation\w\a.dart'), isTrue);
    expect(guard.isScreenFile('lib/features/today/data/a.dart'), isFalse);
    expect(guard.isScreenFile('lib/core/design_system/tokens/palette.dart'), isFalse);
  });
}
