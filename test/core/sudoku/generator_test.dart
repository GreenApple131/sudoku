import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/generator.dart';
import 'package:sudoku/core/sudoku/solver.dart';
import 'package:sudoku/core/sudoku/units.dart';

void main() {
  for (final difficulty in Difficulty.values) {
    test('generates a valid ${difficulty.name} puzzle', () {
      final puzzle = Generator.generate(difficulty, seed: 1);

      expect(puzzle.difficulty, difficulty);
      expect(puzzle.solution.isSolved, isTrue);
      expect(Solver.hasUniqueSolution(puzzle.givens), isTrue);
      expect(Solver.solve(puzzle.givens), puzzle.solution);
      expect(Difficulty.rate(puzzle.givens), difficulty);
      expect(difficulty.allowsClues(puzzle.givens.filledCount), isTrue);
      for (var cell = 0; cell < Units.cellCount; cell++) {
        if (!puzzle.givens.isEmptyAt(cell)) {
          expect(puzzle.givens[cell], puzzle.solution[cell]);
        }
      }
    });
  }

  group('seed', () {
    test('the same seed gives the same puzzle', () {
      for (final difficulty in Difficulty.values) {
        final first = Generator.generate(difficulty, seed: 99);
        final second = Generator.generate(difficulty, seed: 99);
        expect(first.givens, second.givens);
        expect(first.solution, second.solution);
        expect(first.seed, 99);
      }
    });

    test('different seeds give different puzzles', () {
      for (final difficulty in Difficulty.values) {
        expect(
          Generator.generate(difficulty, seed: 1).givens,
          isNot(Generator.generate(difficulty, seed: 2).givens),
        );
      }
    });

    test('levels sharing a seed start from different grids', () {
      final solutions = {
        for (final difficulty in Difficulty.values)
          Generator.generate(difficulty, seed: 1).solution,
      };
      expect(solutions, hasLength(Difficulty.values.length));
    });

    test('seed 1 keeps producing the same puzzles', () {
      // Regression snapshot: if this fails, saved seeds now map to other
      // puzzles. Change it only on purpose.
      const expected = {
        Difficulty.easy: '861.792532.368.9.74..32561.57..463..1489..7.532.1.7..4.325.4..9..5....3...4.....6',
        Difficulty.medium: '3.716..28.1.8.....2...97.....9...7.256....4....24.9.3.98...615.....3.8.6...9...4.',
        Difficulty.hard: '.9.....6.43...1..2..1.......8..4.3.....1.82.57.....8961.59.7........4..1...8...3.',
        Difficulty.expert: '4.1.......6..3.41..52.....3...3.1.9.....7...2....49.......9.....734.6...9.41.76..',
      };
      for (final MapEntry(key: difficulty, value: givens) in expected.entries) {
        expect(
          Generator.generate(difficulty, seed: 1).givens.toString(),
          givens,
          reason: difficulty.name,
        );
      }
    });
  });
}
