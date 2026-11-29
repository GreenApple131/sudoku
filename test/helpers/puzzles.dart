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
