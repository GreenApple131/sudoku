import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/generator.dart';
import 'package:sudoku/core/sudoku/solver.dart';
import 'package:sudoku/core/sudoku/units.dart';

void main() {
  for (final difficulty in Difficulty.values) {
    test('generates a valid ${difficulty.name} puzzle', () {
      final puzzle = Generator.generate(difficulty, Random(1));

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
}
