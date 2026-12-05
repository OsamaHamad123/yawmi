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

  test('only presentation files of features are checked', () {
    expect(guard.isScreenFile('lib/features/today/presentation/a.dart'), isTrue);
    expect(guard.isScreenFile(r'lib\features\today\presentation\w\a.dart'), isTrue);
    expect(guard.isScreenFile('lib/features/today/data/a.dart'), isFalse);
    expect(guard.isScreenFile('lib/core/design_system/tokens/palette.dart'), isFalse);
  });
}
