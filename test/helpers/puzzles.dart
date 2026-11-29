import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/grid.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';

import '../core/sudoku/fixtures.dart';

/// The Wikipedia puzzle (30 givens) as a [Puzzle].
Puzzle wikipedia() => Puzzle(
  givens: Grid.parse(wikipediaPuzzle),
  solution: Grid.parse(wikipediaSolution),
  difficulty: Difficulty.medium,
  seed: 0,
);

/// Index of the first empty cell of the Wikipedia puzzle: row 0, column 2.
const firstEmptyCell = 2;

/// The Wikipedia solution with only [missing] cells left empty.
Puzzle almostSolved({List<int> missing = const [firstEmptyCell]}) {
  var givens = Grid.parse(wikipediaSolution);
  for (final cell in missing) {
    givens = givens.withValue(cell, 0);
  }
  return Puzzle(
    givens: givens,
    solution: Grid.parse(wikipediaSolution),
    difficulty: Difficulty.easy,
    seed: 0,
  );
}
