import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// README: `core/sudoku` must not import Flutter.
void main() {
  test('core/sudoku depends only on dart: libraries and itself', () {
    final files = Directory('lib/core/sudoku')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);

    final directive = RegExp(
      r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
      multiLine: true,
    );
    for (final file in files) {
      for (final match in directive.allMatches(file.readAsStringSync())) {
        final uri = match.group(1)!;
        final allowed =
            (uri.startsWith('dart:') && !uri.startsWith('dart:ui')) ||
            uri.startsWith('package:sudoku/core/sudoku/') ||
            (!uri.contains(':') && !uri.startsWith('..'));
        expect(allowed, isTrue, reason: '${file.path} imports $uri');
      }
    }
  });
}
