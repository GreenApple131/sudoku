import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/grid.dart';
import 'package:sudoku/core/sudoku/logical_solver.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/core/sudoku/seeded_random.dart';
import 'package:sudoku/core/sudoku/solver.dart';
import 'package:sudoku/core/sudoku/units.dart';

/// Generates puzzles of a requested [Difficulty].
abstract final class Generator {
  /// Attempts before giving up; far more than any level needs in practice.
  static const int maxAttempts = 10000;

  /// Generates a puzzle with a unique solution, the techniques required by
  /// [difficulty] and a number of givens within its range.
  ///
  /// Each attempt fills a random grid and clears cells in random order.
  /// A cell stays cleared only if the solution remains unique and the
  /// puzzle does not become harder than requested. Attempts that end at the
  /// wrong level or clue count are discarded.
  ///
  /// The same [seed] and [difficulty] always give the same puzzle.
  static Puzzle generate(Difficulty difficulty, {required int seed}) {
    // Mix the level into the seed so that levels sharing a seed do not
    // start from the same grid.
    final random = SeededRandom(seed ^ (difficulty.index << 32));
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final puzzle = _attempt(difficulty, seed, random);
      if (puzzle != null) return puzzle;
    }
    throw StateError('Could not generate a $difficulty puzzle (seed $seed).');
  }

  static Puzzle? _attempt(
    Difficulty difficulty,
    int seed,
    SeededRandom random,
  ) {
    final solution = Solver.randomSolution(Grid.empty(), random.nextInt)!;
    // Aim for a random clue count within the range, for variety.
    final target =
        difficulty.minClues +
        random.nextInt(difficulty.maxClues - difficulty.minClues + 1);
    final order = List.generate(Units.cellCount, (cell) => cell);
    random.shuffle(order);

    final cells = solution.toValues();
    var clues = Units.cellCount;
    TechniqueTier? tier;
    for (final cell in order) {
      if (clues <= target && tier == difficulty.tier) break;
      if (clues == difficulty.minClues) break;

      final digit = cells[cell];
      cells[cell] = 0;
      final candidate = Grid.fromValues(cells);
      if (!Solver.hasUniqueSolution(candidate)) {
        cells[cell] = digit;
        continue;
      }
      // Expert has no upper technique limit, so rating can wait until the
      // clue count is low enough to matter.
      final skipRating =
          difficulty.tier == TechniqueTier.beyond &&
          clues - 1 > difficulty.maxClues;
      final newTier = skipRating ? null : LogicalSolver(candidate).solve();
      if (newTier != null && newTier.index > difficulty.tier.index) {
        cells[cell] = digit;
        continue;
      }
      clues--;
      tier = newTier;
    }

    if (tier != difficulty.tier || !difficulty.allowsClues(clues)) return null;
    return Puzzle(
      givens: Grid.fromValues(cells),
      solution: solution,
      difficulty: difficulty,
      seed: seed,
    );
  }
}
