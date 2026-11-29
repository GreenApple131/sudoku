import 'package:sudoku/core/sudoku/grid.dart';
import 'package:sudoku/core/sudoku/logical_solver.dart';

/// Puzzle difficulty levels, from easiest to hardest.
///
/// A level is defined by the techniques a puzzle requires and by the number
/// of givens (see README, "Рівні складності").
enum Difficulty {
  easy(tier: TechniqueTier.singles, minClues: 38, maxClues: 45),
  medium(tier: TechniqueTier.singles, minClues: 30, maxClues: 37),
  hard(tier: TechniqueTier.intermediate, minClues: 26, maxClues: 32),
  expert(tier: TechniqueTier.beyond, minClues: 22, maxClues: 29);

  const Difficulty({
    required this.tier,
    required this.minClues,
    required this.maxClues,
  });

  /// Techniques a puzzle of this level requires.
  final TechniqueTier tier;

  /// Fewest givens a puzzle of this level has.
  final int minClues;

  /// Most givens a puzzle of this level has.
  final int maxClues;

  bool allowsClues(int clues) => clues >= minClues && clues <= maxClues;

  /// The level with the given [tier] and number of [clues], or `null` if no
  /// level matches.
  static Difficulty? classify(TechniqueTier tier, int clues) {
    for (final difficulty in values) {
      if (difficulty.tier == tier && difficulty.allowsClues(clues)) {
        return difficulty;
      }
    }
    return null;
  }

  /// Rates [puzzle], which must have a unique solution.
  ///
  /// Returns `null` if the puzzle fits no level, for example when singles
  /// solve it but it has fewer than 30 givens.
  static Difficulty? rate(Grid puzzle) =>
      classify(LogicalSolver(puzzle).solve(), puzzle.filledCount);
}
