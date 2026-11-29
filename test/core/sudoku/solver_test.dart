import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/grid.dart';
import 'package:sudoku/core/sudoku/solver.dart';
import 'package:sudoku/core/sudoku/units.dart';

import 'fixtures.dart';

/// Clears an "unavoidable rectangle" in a solved grid: four cells in two
/// rows, two columns and two boxes holding `a b / b a`. The result has
/// exactly two solutions.
Grid clearSwappableRectangle(Grid solution) {
  for (var r1 = 0; r1 < 9; r1++) {
    for (var r2 = r1 + 1; r2 < 9; r2++) {
      for (var c1 = 0; c1 < 9; c1++) {
        for (var c2 = c1 + 1; c2 < 9; c2++) {
          final sameBand = r1 ~/ 3 == r2 ~/ 3;
          final sameStack = c1 ~/ 3 == c2 ~/ 3;
          if (sameBand == sameStack) continue;
          final a = solution.valueAt(r1, c1);
          final b = solution.valueAt(r1, c2);
          if (solution.valueAt(r2, c1) != b || solution.valueAt(r2, c2) != a) {
            continue;
          }
          return solution
              .withValue(Units.cellAt(r1, c1), 0)
              .withValue(Units.cellAt(r1, c2), 0)
              .withValue(Units.cellAt(r2, c1), 0)
              .withValue(Units.cellAt(r2, c2), 0);
        }
      }
    }
  }
  throw StateError('no swappable rectangle');
}

void main() {
  final puzzle = Grid.parse(wikipediaPuzzle);
  final solution = Grid.parse(wikipediaSolution);

  group('countSolutions', () {
    test('finds exactly one solution of a proper puzzle', () {
      expect(Solver.countSolutions(puzzle), 1);
      expect(Solver.hasUniqueSolution(puzzle), isTrue);
    });

    test('counts a solved grid once', () {
      expect(Solver.countSolutions(solution), 1);
    });

    test('stops at the second solution', () {
      expect(Solver.countSolutions(Grid.empty()), 2);
      expect(Solver.hasUniqueSolution(Grid.empty()), isFalse);
    });

    test('honours a custom limit', () {
      expect(Solver.countSolutions(Grid.empty(), limit: 5), 5);
      expect(Solver.countSolutions(Grid.empty(), limit: 1), 1);
      expect(() => Solver.countSolutions(puzzle, limit: 0), throwsRangeError);
    });

    test('counts both solutions of an unavoidable rectangle', () {
      final ambiguous = clearSwappableRectangle(solution);
      expect(ambiguous.filledCount, 77);
      expect(Solver.countSolutions(ambiguous, limit: 10), 2);
      expect(Solver.hasUniqueSolution(ambiguous), isFalse);
    });

    test('finds no solution when givens conflict', () {
      final conflicting = puzzle.withValue(Units.cellAt(0, 6), 5);
      expect(Solver.countSolutions(conflicting), 0);
      expect(Solver.solve(conflicting), isNull);
    });

    test('finds no solution when a cell has no candidates', () {
      // Row 0 holds 1–8 and column 8 holds a 9, so (0, 8) is impossible,
      // although no two givens conflict.
      var grid = Grid.empty();
      for (var col = 0; col < 8; col++) {
        grid = grid.withValue(Units.cellAt(0, col), col + 1);
      }
      grid = grid.withValue(Units.cellAt(4, 8), 9);
      expect(grid.hasConflicts, isFalse);
      expect(Solver.countSolutions(grid), 0);
      expect(Solver.solve(grid), isNull);
    });
  });

  group('solve', () {
    test('returns the unique solution', () {
      expect(Solver.solve(puzzle), solution);
    });

    test('completes an empty grid into a valid solution', () {
      expect(Solver.solve(Grid.empty())!.isSolved, isTrue);
    });
  });

  group('randomSolution', () {
    test('produces a valid solution that keeps the givens', () {
      final random = Random(1);
      expect(Solver.randomSolution(puzzle, random.nextInt), solution);
      final filled = Solver.randomSolution(Grid.empty(), random.nextInt)!;
      expect(filled.isSolved, isTrue);
    });

    test('depends only on the random sequence', () {
      Grid fill(int seed) =>
          Solver.randomSolution(Grid.empty(), Random(seed).nextInt)!;
      expect(fill(7), fill(7));
      expect(fill(7), isNot(fill(8)));
    });
  });
}
