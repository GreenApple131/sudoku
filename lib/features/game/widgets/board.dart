import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/core/sudoku/digit_mask.dart';
import 'package:sudoku/core/sudoku/units.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/theme/board_colors.dart';

/// How a cell is highlighted relative to the selected cell.
enum CellHighlight { none, related, sameDigit, selected }

/// The 9×9 board. Fills the largest square that fits its constraints.
class Board extends StatelessWidget {
  const Board({this.showErrors = true, super.key});

  /// Whether digits that differ from the solution are marked.
  final bool showErrors;

  @override
  Widget build(BuildContext context) {
    // Rebuilds only when a move or the selection changes the board, not for
    // the notes switch or other controller updates.
    context.select<GameController, (int, int?)>(
      (controller) => (controller.game.revision, controller.selected),
    );
    final controller = context.read<GameController>();
    final game = controller.game;
    final colors = BoardColors.of(Theme.of(context).colorScheme);
    final selected = controller.selected;
    final selectedValue = selected == null ? 0 : game.valueAt(selected);

    CellHighlight highlightOf(int cell) {
      if (selected == null) return CellHighlight.none;
      if (cell == selected) return CellHighlight.selected;
      if (selectedValue != 0 && game.valueAt(cell) == selectedValue) {
        return CellHighlight.sameDigit;
      }
      final related =
          Units.rowOf[cell] == Units.rowOf[selected] ||
          Units.colOf[cell] == Units.colOf[selected] ||
          Units.boxOf[cell] == Units.boxOf[selected];
      return related ? CellHighlight.related : CellHighlight.none;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final cellSize = side / Units.size;
        // Its own layer: the timer, button ripples and other changes around
        // the board do not repaint its 81 cells.
        return RepaintBoundary(
          child: SizedBox.square(
            dimension: side,
            child: Stack(
              children: [
                Column(
                  children: [
                    for (final row in Units.rows)
                      Row(
                        children: [
                          for (final cell in row)
                            BoardCell(
                              key: ValueKey('cell-$cell'),
                              index: cell,
                              value: game.valueAt(cell),
                              notes: game.notesAt(cell),
                              isGiven: game.isGiven(cell),
                              isHinted: game.isHinted(cell),
                              isError: showErrors && game.isWrong(cell),
                              highlight: highlightOf(cell),
                              size: cellSize,
                              colors: colors,
                              onTap: () => controller.select(cell),
                            ),
                        ],
                      ),
                  ],
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _GridLinesPainter(colors)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One cell of the board.
///
/// Screen readers announce it as one node: its position, then its digit or
/// notes and state, for example "Row 1, column 3, 5, mistake".
class BoardCell extends StatelessWidget {
  const BoardCell({
    required this.index,
    required this.value,
    required this.notes,
    required this.isGiven,
    required this.isHinted,
    required this.isError,
    required this.highlight,
    required this.size,
    required this.colors,
    required this.onTap,
    super.key,
  });

  /// Position on the board, 0–80 in reading order.
  final int index;
  final int value;

  /// Notes as a digit mask; shown only while [value] is 0.
  final int notes;
  final bool isGiven;
  final bool isHinted;

  /// Marks a wrong digit with the error color and an underline.
  final bool isError;
  final CellHighlight highlight;
  final double size;
  final BoardColors colors;
  final VoidCallback onTap;

  /// What a screen reader says about the cell's contents.
  String _describe(AppLocalizations l10n) => [
    if (value != 0)
      '$value'
    else if (notes != 0)
      l10n.cellNotes(DigitMask.digits(notes).join(', '))
    else
      l10n.cellEmpty,
    if (isGiven) l10n.cellGiven,
    if (isHinted) l10n.cellHinted,
    if (isError) l10n.cellMistake,
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final background = switch (highlight) {
      CellHighlight.none => colors.background,
      CellHighlight.related => colors.related,
      CellHighlight.sameDigit => colors.sameDigit,
      CellHighlight.selected => colors.selected,
    };
    return Semantics(
      container: true,
      selected: highlight == CellHighlight.selected,
      label: l10n.cellPosition(Units.rowOf[index] + 1, Units.colOf[index] + 1),
      value: _describe(l10n),
      onTap: onTap,
      // The value above already says what the texts inside would.
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        excludeFromSemantics: true,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background,
            // The ring marks the selection by shape as well as by color.
            border: highlight == CellHighlight.selected
                ? Border.all(color: colors.selectionRing, width: 2)
                : null,
          ),
          alignment: Alignment.center,
          child: value == 0
              ? (notes == 0
                    ? null
                    : _Notes(notes: notes, size: size, colors: colors))
              : Text(
                  '$value',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: size * 0.6,
                    height: 1,
                    fontWeight: isGiven ? FontWeight.w500 : FontWeight.w400,
                    color: isError
                        ? colors.errorText
                        : isGiven
                        ? colors.givenText
                        : colors.enteredText,
                    // The underline marks errors by shape as well as color.
                    decoration: isError ? TextDecoration.underline : null,
                    decorationColor: colors.errorText,
                    decorationThickness: 2.5,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Notes laid out as a 3×3 grid, each digit in its own position.
class _Notes extends StatelessWidget {
  const _Notes({required this.notes, required this.size, required this.colors});

  final int notes;
  final double size;
  final BoardColors colors;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: size * 0.26,
      height: 1,
      color: colors.noteText,
    );
    return Padding(
      padding: EdgeInsets.all(size * 0.06),
      child: Column(
        children: [
          for (var row = 0; row < 3; row++)
            Expanded(
              child: Row(
                children: [
                  for (var col = 0; col < 3; col++)
                    Expanded(
                      child: Center(
                        child: notes & DigitMask.of(row * 3 + col + 1) == 0
                            ? null
                            : Text(
                                '${row * 3 + col + 1}',
                                textScaler: TextScaler.noScaling,
                                style: style,
                              ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GridLinesPainter extends CustomPainter {
  _GridLinesPainter(this.colors);

  final BoardColors colors;

  static const double _thin = 1;
  static const double _thick = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / Units.size;
    final thin = Paint()
      ..color = colors.thinLine
      ..strokeWidth = _thin;
    final thick = Paint()
      ..color = colors.thickLine
      ..strokeWidth = _thick;

    for (var i = 1; i < Units.size; i++) {
      if (i % 3 == 0) continue;
      final offset = i * step;
      canvas
        ..drawLine(Offset(offset, 0), Offset(offset, size.height), thin)
        ..drawLine(Offset(0, offset), Offset(size.width, offset), thin);
    }
    for (var i = 3; i < Units.size; i += 3) {
      final offset = i * step;
      canvas
        ..drawLine(Offset(offset, 0), Offset(offset, size.height), thick)
        ..drawLine(Offset(0, offset), Offset(size.width, offset), thick);
    }
    final outline = Paint()
      ..color = colors.thickLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = _thick;
    canvas.drawRect((Offset.zero & size).deflate(_thick / 2), outline);
  }

  @override
  bool shouldRepaint(_GridLinesPainter oldDelegate) =>
      oldDelegate.colors.thinLine != colors.thinLine ||
      oldDelegate.colors.thickLine != colors.thickLine;
}
