import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/theme/app_theme.dart';
import 'package:sudoku/theme/board_colors.dart';

import 'app_theme_test.dart' show contrastRatio;

void main() {
  final themes = {'light': AppTheme.light(), 'dark': AppTheme.dark()};

  for (final MapEntry(key: name, value: theme) in themes.entries) {
    group('$name board', () {
      final colors = BoardColors.of(theme.colorScheme);

      test('highlights are distinct from each other', () {
        expect(colors.backgrounds.toSet(), hasLength(4));
      });

      // Digits are large text (WCAG: 3:1); notes are small (4.5:1).
      for (final (label, text, minimum) in [
        ('given digits', colors.givenText, 4.5),
        ('entered digits', colors.enteredText, 3.0),
        ('wrong digits', colors.errorText, 3.0),
        ('notes', colors.noteText, 4.5),
      ]) {
        test('$label are readable on every background', () {
          for (final background in colors.backgrounds) {
            expect(
              contrastRatio(text, background),
              greaterThanOrEqualTo(minimum),
              reason: '$label on $background',
            );
          }
        });
      }

      test('the selection ring stands out from the selected cell', () {
        expect(
          contrastRatio(colors.selectionRing, colors.selected),
          greaterThanOrEqualTo(3),
        );
      });
    });
  }
}
