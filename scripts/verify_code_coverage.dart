// ignore_for_file: avoid_print
import 'dart:io';

/// Real code-coverage report for domain logic.
///
/// Usage:
///   flutter test --coverage
///   dart run scripts/verify_code_coverage.dart [--min=80]
///
/// Reads `coverage/lcov.info` produced by `flutter test --coverage`, computes line coverage for
/// every file under a `domain/` folder, and writes `docs/code_coverage_report.artifact.md`.
/// Exits with code 1 when overall domain coverage is below the threshold (useful in CI).
void main(List<String> args) async {
  final minArg = args.firstWhere((a) => a.startsWith('--min='), orElse: () => '--min=80');
  final threshold = double.parse(minArg.split('=').last);

  final lcov = File('coverage/lcov.info');
  if (!lcov.existsSync()) {
    stderr.writeln('coverage/lcov.info not found. Run `flutter test --coverage` first.');
    exit(2);
  }

  // Parse lcov: SF:<file> ... LF:<lines found> LH:<lines hit> end_of_record
  final covered = <String, ({int found, int hit})>{};
  String? current;
  var found = 0, hit = 0;
  for (final line in lcov.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3).replaceAll(r'\', '/');
      found = 0;
      hit = 0;
    } else if (line.startsWith('LF:')) {
      found = int.parse(line.substring(3));
    } else if (line.startsWith('LH:')) {
      hit = int.parse(line.substring(3));
    } else if (line == 'end_of_record' && current != null) {
      covered[current] = (found: found, hit: hit);
      current = null;
    }
  }

  // Every domain file counts – files never loaded by a test are reported as 0%.
  final domainFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => f.path.replaceAll(r'\', '/'))
      .where((p) => p.endsWith('.dart') && p.contains('/domain/'))
      .toList()
    ..sort();

  var totalFound = 0, totalHit = 0;
  final rows = <String>[];
  for (final path in domainFiles) {
    final entry = covered.entries.where((e) => e.key.endsWith(path)).map((e) => e.value).firstOrNull;
    final f = entry?.found ?? _countExecutableLines(path);
    final h = entry?.hit ?? 0;
    totalFound += f;
    totalHit += h;
    final pct = f == 0 ? 100.0 : h * 100 / f;
    final module = path.contains('/features/') ? path.split('/features/').last.split('/').first : 'core';
    rows.add('| `$path` | `$module` | $h / $f | ${pct.toStringAsFixed(1)}% | ${pct >= threshold ? '✅' : '⚠️'} |');
  }

  final overall = totalFound == 0 ? 100.0 : totalHit * 100 / totalFound;
  final passed = overall >= threshold;

  final report = StringBuffer()
    ..writeln('# Final APP – Domain Code Coverage Report\n')
    ..writeln('Generated on: ${DateTime.now().toIso8601String()}  ')
    ..writeln('Source: `coverage/lcov.info` from `flutter test --coverage` (measured, not estimated).\n')
    ..writeln('## Summary')
    ..writeln('- Domain files: ${domainFiles.length}')
    ..writeln('- Lines hit / found: $totalHit / $totalFound')
    ..writeln('- **Overall domain line coverage: ${overall.toStringAsFixed(1)}%** (threshold ${threshold.toStringAsFixed(0)}%)')
    ..writeln('- Status: **${passed ? 'PASSED' : 'BELOW THRESHOLD'}**\n')
    ..writeln('## Per-file coverage\n')
    ..writeln('| File | Module | Lines hit / found | Coverage | ≥ ${threshold.toStringAsFixed(0)}% |')
    ..writeln('|------|--------|-------------------|----------|----|')
    ..writeAll(rows, '\n')
    ..writeln();

  final out = File('docs/code_coverage_report.artifact.md');
  await out.parent.create(recursive: true);
  await out.writeAsString(report.toString());

  print('Overall domain coverage: ${overall.toStringAsFixed(1)}% ($totalHit/$totalFound lines)');
  print('Report written to ${out.path}');
  if (!passed) exit(1);
}

/// Rough count of executable lines for files no test ever imported (so they show as 0%).
int _countExecutableLines(String path) {
  return File(path).readAsLinesSync().where((l) {
    final t = l.trim();
    return t.isNotEmpty &&
        !t.startsWith('//') &&
        !t.startsWith('import ') &&
        !t.startsWith('export ') &&
        t != '}' &&
        t != '{' &&
        !t.startsWith('@');
  }).length;
}
