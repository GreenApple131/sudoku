import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/generator.dart';
import 'package:sudoku/core/sudoku/logical_solver.dart';
import 'package:sudoku/core/sudoku/solver.dart';
import 'package:sudoku/core/sudoku/units.dart';

/// Fixed seeds used for every level.
final seeds = [for (var seed = 1; seed <= 20; seed++) seed];

void main() {
  for (final difficulty in Difficulty.values) {
    group('${difficulty.name} (${difficulty.minClues}–'
        '${difficulty.maxClues} givens)', () {
      for (final seed in seeds) {
        test('seed $seed', () {
          final puzzle = Generator.generate(difficulty, seed: seed);
          final givens = puzzle.givens;

          // Exactly one solution, and it is the one returned.
          expect(Solver.countSolutions(givens), 1);
          expect(Solver.solve(givens), puzzle.solution);
          expect(puzzle.solution.isSolved, isTrue);
          for (var cell = 0; cell < Units.cellCount; cell++) {
            if (!givens.isEmptyAt(cell)) {
              expect(givens[cell], puzzle.solution[cell], reason: 'cell $cell');
            }
          }

          // The right techniques and number of givens.
          expect(LogicalSolver(givens).solve(), difficulty.tier);
          expect(
            givens.filledCount,
            inInclusiveRange(difficulty.minClues, difficulty.maxClues),
          );
          expect(Difficulty.rate(givens), difficulty);
          expect(puzzle.difficulty, difficulty);
          expect(puzzle.seed, seed);
        });
      }

      test('all ${seeds.length} puzzles differ', () {
        final puzzles = {
          for (final seed in seeds)
            Generator.generate(difficulty, seed: seed).givens,
        };
        expect(puzzles, hasLength(seeds.length));
      });
    });
  }
}
