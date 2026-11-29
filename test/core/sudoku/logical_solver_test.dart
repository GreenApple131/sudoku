import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/digit_mask.dart';
import 'package:sudoku/core/sudoku/grid.dart';
import 'package:sudoku/core/sudoku/logical_solver.dart';
import 'package:sudoku/core/sudoku/solver.dart';
import 'package:sudoku/core/sudoku/units.dart';

import 'fixtures.dart';

/// An empty board where every cell still has all nine candidates.
LogicalSolver openBoard() => LogicalSolver.fromState(
  values: List.filled(Units.cellCount, 0),
  candidates: List.filled(Units.cellCount, DigitMask.all),
);

bool hasCandidate(LogicalSolver solver, int row, int col, int digit) =>
    solver.candidates[Units.cellAt(row, col)] & DigitMask.of(digit) != 0;

void removeCandidate(LogicalSolver solver, int row, int col, int digit) =>
    solver.candidates[Units.cellAt(row, col)] &= ~DigitMask.of(digit);

/// A puzzle made by clearing cells of a random solution in random order
/// for as long as the solution stays unique.
({Grid puzzle, Grid solution}) randomMinimalPuzzle(int seed) {
  final random = Random(seed);
  final solution = Solver.randomSolution(Grid.empty(), random.nextInt)!;
  var puzzle = solution;
  final order = List.generate(Units.cellCount, (cell) => cell)..shuffle(random);
  for (final cell in order) {
    final candidate = puzzle.withValue(cell, 0);
    if (Solver.hasUniqueSolution(candidate)) puzzle = candidate;
  }
  return (puzzle: puzzle, solution: solution);
}

void main() {
  group('solve', () {
    test('solves the Wikipedia puzzle with singles', () {
      final solver = LogicalSolver(Grid.parse(wikipediaPuzzle));
      expect(solver.solve(), TechniqueTier.singles);
      expect(solver.grid, Grid.parse(wikipediaSolution));
    });

    test('cannot finish AI Escargot', () {
      final puzzle = Grid.parse(escargotPuzzle);
      expect(Solver.hasUniqueSolution(puzzle), isTrue);
      final solver = LogicalSolver(puzzle);
      expect(solver.solve(), TechniqueTier.beyond);
      expect(solver.isSolved, isFalse);
    });

    test('reports a puzzle without a solution', () {
      // (0, 8) has no candidates: row 0 holds 1–8, column 8 holds a 9.
      var grid = Grid.empty();
      for (var col = 0; col < 8; col++) {
        grid = grid.withValue(Units.cellAt(0, col), col + 1);
      }
      grid = grid.withValue(Units.cellAt(4, 8), 9);
      expect(() => LogicalSolver(grid).solve(), throwsStateError);
    });

    test('never contradicts the real solution', () {
      // Minimal puzzles cover all three tiers; the solver may get stuck,
      // but every value it places and every candidate it keeps must agree
      // with the unique solution.
      final tiers = <TechniqueTier>{};
      for (var seed = 0; seed < 40; seed++) {
        final (:puzzle, :solution) = randomMinimalPuzzle(seed);
        final solver = LogicalSolver(puzzle);
        final tier = solver.solve();
        tiers.add(tier);
        for (var cell = 0; cell < Units.cellCount; cell++) {
          final value = solver.values[cell];
          if (value != 0) {
            expect(value, solution[cell], reason: 'seed $seed, cell $cell');
          } else {
            expect(
              solver.candidates[cell] & DigitMask.of(solution[cell]),
              isNonZero,
              reason: 'seed $seed, cell $cell lost its solution digit',
            );
          }
        }
        expect(solver.isSolved, tier != TechniqueTier.beyond);
      }
      expect(tiers, TechniqueTier.values.toSet());
    });
  });

  group('initial candidates', () {
    test('exclude digits of peers', () {
      final solver = LogicalSolver(Grid.parse(wikipediaPuzzle));
      // (0, 2): row 0 has 5 3 7, column 2 has 8, box 0 has 5 3 6 9 8.
      expect(DigitMask.digits(solver.candidates[Units.cellAt(0, 2)]), [
        1,
        2,
        4,
      ]);
      expect(solver.candidates[Units.cellAt(0, 0)], 0);
    });
  });

  group('singles', () {
    test('a naked single is placed and removed from peers', () {
      final solver = openBoard();
      final cell = Units.cellAt(4, 4);
      solver.candidates[cell] = DigitMask.of(7);
      expect(solver.applyNakedSingles(), isTrue);
      expect(solver.values[cell], 7);
      for (final peer in Units.peers[cell]) {
        expect(solver.candidates[peer] & DigitMask.of(7), 0);
      }
    });

    test('a hidden single is placed', () {
      final solver = openBoard();
      for (var col = 0; col < 9; col++) {
        if (col != 4) removeCandidate(solver, 0, col, 5);
      }
      expect(solver.applyNakedSingles(), isFalse);
      expect(solver.applyHiddenSingles(), isTrue);
      expect(solver.values[Units.cellAt(0, 4)], 5);
      expect(hasCandidate(solver, 8, 4, 5), isFalse);
    });

    test('nothing applies on an open board', () {
      final solver = openBoard();
      expect(solver.applyNakedSingles(), isFalse);
      expect(solver.applyHiddenSingles(), isFalse);
      expect(solver.applyLockedCandidates(), isFalse);
      expect(solver.applyNakedPairs(), isFalse);
    });
  });

  group('locked candidates', () {
    test('pointing along a row', () {
      // In box 0, digit 1 fits only in row 0.
      final solver = openBoard();
      for (final row in [1, 2]) {
        for (var col = 0; col < 3; col++) {
          removeCandidate(solver, row, col, 1);
        }
      }
      expect(solver.applyLockedCandidates(), isTrue);
      for (var col = 0; col < 9; col++) {
        expect(hasCandidate(solver, 0, col, 1), col < 3, reason: 'col $col');
      }
      expect(hasCandidate(solver, 1, 5, 1), isTrue);
    });

    test('pointing along a column', () {
      // In box 0, digit 1 fits only in column 0.
      final solver = openBoard();
      for (var row = 0; row < 3; row++) {
        for (final col in [1, 2]) {
          removeCandidate(solver, row, col, 1);
        }
      }
      expect(solver.applyLockedCandidates(), isTrue);
      for (var row = 0; row < 9; row++) {
        expect(hasCandidate(solver, row, 0, 1), row < 3, reason: 'row $row');
      }
      expect(hasCandidate(solver, 5, 1, 1), isTrue);
    });

    test('claiming from a row', () {
      // In row 0, digit 1 fits only in box 0.
      final solver = openBoard();
      for (var col = 3; col < 9; col++) {
        removeCandidate(solver, 0, col, 1);
      }
      expect(solver.applyLockedCandidates(), isTrue);
      for (final row in [1, 2]) {
        for (var col = 0; col < 3; col++) {
          expect(hasCandidate(solver, row, col, 1), isFalse);
        }
      }
      expect(hasCandidate(solver, 0, 0, 1), isTrue);
      expect(hasCandidate(solver, 1, 3, 1), isTrue);
    });

    test('claiming from a column', () {
      // In column 0, digit 1 fits only in box 0.
      final solver = openBoard();
      for (var row = 3; row < 9; row++) {
        removeCandidate(solver, row, 0, 1);
      }
      expect(solver.applyLockedCandidates(), isTrue);
      for (var row = 0; row < 3; row++) {
        for (final col in [1, 2]) {
          expect(hasCandidate(solver, row, col, 1), isFalse);
        }
      }
      expect(hasCandidate(solver, 0, 0, 1), isTrue);
      expect(hasCandidate(solver, 3, 1, 1), isTrue);
    });
  });

  group('naked pairs', () {
    test('remove the pair from the rest of every shared unit', () {
      final solver = openBoard();
      final pair = DigitMask.of(1) | DigitMask.of(2);
      solver.candidates[Units.cellAt(0, 0)] = pair;
      solver.candidates[Units.cellAt(0, 1)] = pair;

      expect(solver.applyNakedPairs(), isTrue);

      expect(solver.candidates[Units.cellAt(0, 0)], pair);
      expect(solver.candidates[Units.cellAt(0, 1)], pair);
      // Same row and same box lose both digits.
      for (final cell in {...Units.rows[0], ...Units.boxes[0]}) {
        if (cell == Units.cellAt(0, 0) || cell == Units.cellAt(0, 1)) continue;
        expect(solver.candidates[cell] & pair, 0, reason: 'cell $cell');
      }
      // Other cells keep them.
      expect(solver.candidates[Units.cellAt(4, 0)] & pair, pair);
      expect(solver.candidates[Units.cellAt(1, 5)] & pair, pair);
    });

    test('ignore two cells with different pairs', () {
      final solver = openBoard();
      solver.candidates[Units.cellAt(0, 0)] = DigitMask.of(1) | DigitMask.of(2);
      solver.candidates[Units.cellAt(0, 1)] = DigitMask.of(1) | DigitMask.of(3);
      expect(solver.applyNakedPairs(), isFalse);
    });
  });
}
