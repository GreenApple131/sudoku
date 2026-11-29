import 'package:material_ui/material_ui.dart';

/// Colors of the sudoku board, derived from the app's color scheme.
@immutable
final class BoardColors {
  BoardColors.of(ColorScheme scheme)
    : background = scheme.surface,
      related = scheme.surfaceContainerHighest,
      sameDigit = Color.alphaBlend(
        scheme.primary.withValues(alpha: 0.22),
        scheme.surface,
      ),
      selected = scheme.primaryContainer,
      selectionRing = scheme.primary,
      givenText = scheme.onSurface,
      enteredText = scheme.primary,
      errorText = scheme.error,
      noteText = scheme.onSurfaceVariant,
      thinLine = scheme.outlineVariant,
      thickLine = scheme.onSurfaceVariant;

  /// Cells with no highlight.
  final Color background;

  /// Cells in the selected cell's row, column or box.
  final Color related;

  /// Cells holding the same digit as the selected cell.
  final Color sameDigit;

  /// The selected cell, which also gets a [selectionRing].
  final Color selected;
  final Color selectionRing;

  final Color givenText;
  final Color enteredText;
  final Color errorText;
  final Color noteText;

  /// Lines between cells, and between boxes.
  final Color thinLine;
  final Color thickLine;

  /// All cell backgrounds, for contrast checks.
  List<Color> get backgrounds => [background, related, sameDigit, selected];
}
