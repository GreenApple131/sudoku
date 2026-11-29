import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/grid.dart';
import 'package:sudoku/core/sudoku/logical_solver.dart';

import 'fixtures.dart';

void main() {
  test('levels follow the README table', () {
    expect(Difficulty.easy.tier, TechniqueTier.singles);
    expect((Difficulty.easy.minClues, Difficulty.easy.maxClues), (38, 45));
    expect(Difficulty.medium.tier, TechniqueTier.singles);
    expect((Difficulty.medium.minClues, Difficulty.medium.maxClues), (30, 37));
    expect(Difficulty.hard.tier, TechniqueTier.intermediate);
    expect((Difficulty.hard.minClues, Difficulty.hard.maxClues), (26, 32));
    expect(Difficulty.expert.tier, TechniqueTier.beyond);
    expect((Difficulty.expert.minClues, Difficulty.expert.maxClues), (22, 29));
  });

  group('classify', () {
    test('uses techniques and clue count', () {
      expect(Difficulty.classify(TechniqueTier.singles, 45), Difficulty.easy);
      expect(Difficulty.classify(TechniqueTier.singles, 38), Difficulty.easy);
      expect(Difficulty.classify(TechniqueTier.singles, 37), Difficulty.medium);
      expect(Difficulty.classify(TechniqueTier.singles, 30), Difficulty.medium);
      expect(
        Difficulty.classify(TechniqueTier.intermediate, 32),
        Difficulty.hard,
      );
      expect(
        Difficulty.classify(TechniqueTier.intermediate, 26),
        Difficulty.hard,
      );
      expect(Difficulty.classify(TechniqueTier.beyond, 29), Difficulty.expert);
      expect(Difficulty.classify(TechniqueTier.beyond, 22), Difficulty.expert);
    });

    test('returns null outside every range', () {
      expect(Difficulty.classify(TechniqueTier.singles, 46), isNull);
      expect(Difficulty.classify(TechniqueTier.singles, 29), isNull);
      expect(Difficulty.classify(TechniqueTier.intermediate, 33), isNull);
      expect(Difficulty.classify(TechniqueTier.intermediate, 25), isNull);
      expect(Difficulty.classify(TechniqueTier.beyond, 30), isNull);
      expect(Difficulty.classify(TechniqueTier.beyond, 21), isNull);
    });
  });

  group('rate', () {
    test('the Wikipedia puzzle (30 givens, singles) is medium', () {
      expect(Difficulty.rate(Grid.parse(wikipediaPuzzle)), Difficulty.medium);
    });

    test('AI Escargot (23 givens) is expert', () {
      final puzzle = Grid.parse(escargotPuzzle);
      expect(puzzle.filledCount, 23);
      expect(Difficulty.rate(puzzle), Difficulty.expert);
    });
  });
}
