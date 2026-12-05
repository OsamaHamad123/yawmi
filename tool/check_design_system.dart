// Design-system guardrail (CI): screens use only lib/core/design_system/.
//
//   dart run tool/check_design_system.dart
//
// Fails (exit 1) if any file under lib/features/**/presentation/ :
//   * imports package:phosphor_flutter   (use DsIcons instead), or
//   * writes a raw color: `Color(0x...)` or `Colors.xxx`
//     (use context.ds.colors / palette tokens).
//
// Escape hatch, only where truly needed: end the line with
//   // ds-allow: <why>
// or add the file to [allowlist] below with the reason. Both show up in
// review, which is the point.
import 'dart:io';

/// path (forward slashes, from the repo root) -> why it may break the rules.
const allowlist = <String, String>{};

final _rules = <(RegExp, String)>[
  (RegExp(r'''import\s+['"]package:phosphor_flutter'''), 'imports phosphor_flutter (use DsIcons)'),
  (RegExp(r'\bColor\(\s*0x'), 'raw Color(0x...) literal (use ds.colors)'),
  (RegExp(r'\bColors\.'), 'Material Colors.* (use ds.colors)'),
];

const _allowMarker = '// ds-allow:';

/// Violations in one file's [source], as `path:line: message`.
List<String> violations(String path, String source) {
  final out = <String>[];
  final lines = source.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.contains(_allowMarker)) continue;
    // Ignore what follows a line comment (docs may mention Colors.red).
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('//')) continue;
    final code = _stripTrailingComment(line);
    for (final (re, msg) in _rules) {
      if (re.hasMatch(code)) out.add('$path:${i + 1}: $msg');
    }
  }
  return out;
}

/// Drops a trailing `// ...` that is not inside a string literal.
String _stripTrailingComment(String line) {
  String? quote;
  for (var i = 0; i < line.length - 1; i++) {
    final c = line[i];
    if (quote != null) {
      if (c == r'\') {
        i++;
      } else if (c == quote) {
        quote = null;
      }
    } else if (c == "'" || c == '"') {
      quote = c;
    } else if (c == '/' && line[i + 1] == '/') {
      return line.substring(0, i);
    }
  }
  return line;
}

bool isScreenFile(String path) {
  final p = path.replaceAll(r'\', '/');
  return p.startsWith('lib/features/') && p.contains('/presentation/') && p.endsWith('.dart');
}

void main() {
  final root = Directory('lib/features');
  if (!root.existsSync()) {
    stderr.writeln('Run from the repo root.');
    exit(2);
  }
  final problems = <String>[];
  var files = 0;
  for (final f in root.listSync(recursive: true).whereType<File>()) {
    final path = f.path.replaceAll(r'\', '/');
    if (!isScreenFile(path) || allowlist.containsKey(path)) continue;
    files++;
    problems.addAll(violations(path, f.readAsStringSync()));
  }
  if (problems.isEmpty) {
    stdout.writeln('Design-system guardrail: $files presentation files clean.');
    return;
  }
  for (final p in problems) {
    stdout.writeln('::error::$p');
  }
  stdout.writeln(
    '\n${problems.length} design-system violation(s). Use lib/core/design_system/ '
    '(DsIcons, context.ds.colors), or add `$_allowMarker <why>` if truly needed.',
  );
  exit(1);
}
