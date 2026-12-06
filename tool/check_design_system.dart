// Design-system guardrail (CI): screens use only lib/core/design_system/.
//
//   dart run tool/check_design_system.dart
//
// Fails (exit 1) if any file under lib/features/**/presentation/ :
//   * imports package:phosphor_flutter   (use DsIcons instead), or
//   * writes a raw color: `Color(0x...)` or `Colors.xxx`
//     (use context.ds.colors / palette tokens), or
//   * spaces with raw numbers: `SizedBox(height: 12)` as a gap (a SizedBox
//     with a `child:` on the same line is a size, not a gap, and passes), or
//     a non-zero number inside `EdgeInsets*.xxx(...)` (use ds.space / DsGap),
//   * builds its own tappable with `GestureDetector(` (use a Ds* component
//     or InkWell + Semantics: ripple, focus and TalkBack come for free).
//
// Escape hatch, only where truly needed: end the line with
//   // ds-allow: <why>
// or list the file + rule in tool/design_system_allowlist.txt (spacing and
// gesture rules only; colors and icons have no file-level escape). Both show
// up in review, which is the point.
import 'dart:io';

/// Rule ids the allowlist file may waive for a whole file.
const waivableRules = {'raw-spacing', 'gesture-detector'};

/// `<path> <rule-id>  # why`, one per line.
const allowlistFile = 'tool/design_system_allowlist.txt';

final _rules = <(String, RegExp, String)>[
  (
    'phosphor',
    RegExp(r'''import\s+['"]package:phosphor_flutter'''),
    'imports phosphor_flutter (use DsIcons)',
  ),
  ('raw-color', RegExp(r'\bColor\(\s*0x'), 'raw Color(0x...) literal (use ds.colors)'),
  ('raw-color', RegExp(r'\bColors\.'), 'Material Colors.* (use ds.colors)'),
  (
    'gesture-detector',
    RegExp(r'\bGestureDetector\('),
    'GestureDetector( (use a Ds* component, or InkWell + Semantics)',
  ),
];

/// A non-zero number literal (`12`, `0.5`), not part of a name or a member,
/// and not math on a token (`ds.space.x1 / 2` is fine).
final _number = RegExp(r'(?<![\w.$]|[/*]\s*)(?:[1-9]\d*(?:\.\d+)?|0\.\d*[1-9]\d*)(?![\w.])');
final _edgeInsets = RegExp(r'\bEdgeInsets(?:Directional)?\.\w+\(([^)]*)');
final _sizedBoxGap = RegExp(r'\bSizedBox\(\s*(?:height|width)\s*:\s*([^,)]+)');

/// Raw-number spacing on one line of code, or null.
String? _spacing(String code) {
  for (final m in _edgeInsets.allMatches(code)) {
    if (_number.hasMatch(m.group(1)!)) return 'raw number in EdgeInsets (use ds.space)';
  }
  final box = _sizedBoxGap.firstMatch(code);
  if (box != null && !code.contains('child:') && _number.hasMatch(box.group(1)!)) {
    return 'raw SizedBox gap (use ds.space / DsGap)';
  }
  return null;
}

/// Parses the allowlist file into path -> waived rule ids.
Map<String, Set<String>> parseAllowlist(String text) {
  final out = <String, Set<String>>{};
  for (final raw in text.split('\n')) {
    final line = raw.split('#').first.trim();
    if (line.isEmpty) continue;
    final parts = line.split(RegExp(r'\s+'));
    if (parts.length != 2 || !waivableRules.contains(parts[1])) {
      throw FormatException('Bad allowlist line (want "<path> <rule-id>"): $raw');
    }
    out.putIfAbsent(parts[0], () => {}).add(parts[1]);
  }
  return out;
}

const _allowMarker = '// ds-allow:';

/// Violations in one file's [source], as `path:line: message`. Rules in
/// [waived] (from the allowlist file) are skipped.
List<String> violations(String path, String source, {Set<String> waived = const {}}) {
  final out = <String>[];
  final lines = source.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.contains(_allowMarker)) continue;
    // Ignore what follows a line comment (docs may mention Colors.red).
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('//')) continue;
    final code = _stripTrailingComment(line);
    for (final (id, re, msg) in _rules) {
      if (!waived.contains(id) && re.hasMatch(code)) out.add('$path:${i + 1}: $msg');
    }
    if (!waived.contains('raw-spacing')) {
      final msg = _spacing(code);
      if (msg != null) out.add('$path:${i + 1}: $msg');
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
  final allowFile = File(allowlistFile);
  final allowlist = allowFile.existsSync()
      ? parseAllowlist(allowFile.readAsStringSync())
      : <String, Set<String>>{};
  final problems = <String>[];
  var files = 0;
  for (final f in root.listSync(recursive: true).whereType<File>()) {
    final path = f.path.replaceAll(r'\', '/');
    if (!isScreenFile(path)) continue;
    files++;
    problems.addAll(violations(path, f.readAsStringSync(), waived: allowlist[path] ?? const {}));
  }
  // A fixed file must leave the list, so it can't silently regress.
  for (final path in allowlist.keys) {
    if (!File(path).existsSync()) {
      problems.add('$allowlistFile: $path does not exist (remove the line)');
    }
  }
  if (problems.isEmpty) {
    stdout.writeln(
      'Design-system guardrail: $files presentation files clean '
      '(${allowlist.length} allowlisted).',
    );
    return;
  }
  for (final p in problems) {
    stdout.writeln('::error::$p');
  }
  stdout.writeln(
    '\n${problems.length} design-system violation(s). Use lib/core/design_system/ '
    '(DsIcons, context.ds.colors, ds.space), or add `$_allowMarker <why>` if truly needed.',
  );
  exit(1);
}
