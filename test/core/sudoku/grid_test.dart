import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/grid.dart';
import 'package:sudoku/core/sudoku/units.dart';

import 'fixtures.dart';

void main() {
  group('parsing', () {
    test('round-trips through toString', () {
      final grid = Grid.parse(wikipediaPuzzle);
      expect(grid.toString(), wikipediaPuzzle);
      expect(grid.valueAt(0, 0), 5);
      expect(grid.valueAt(0, 2), 0);
      expect(grid[80], 9);
    });

    test('accepts 0 for empty cells and ignores whitespace', () {
      final text = wikipediaPuzzle.replaceAll('.', '0');
      final spaced = [
        for (var row = 0; row < 9; row++) text.substring(row * 9, row * 9 + 9),
      ].join('\n');
      expect(Grid.parse(spaced), Grid.parse(wikipediaPuzzle));
    });

    test('rejects wrong length and unexpected characters', () {
      expect(() => Grid.parse('123'), throwsFormatException);
      expect(
        () => Grid.parse('x${wikipediaPuzzle.substring(1)}'),
        throwsFormatException,
      );
    });
  });

  group('fromValues', () {
    test('rejects wrong length and out-of-range values', () {
      expect(() => Grid.fromValues([1, 2, 3]), throwsArgumentError);
      expect(
        () => Grid.fromValues(List.filled(Units.cellCount, 10)),
        throwsRangeError,
      );
      expect(
        () => Grid.fromValues(List.filled(Units.cellCount, -1)),
        throwsRangeError,
      );
    });

    test('keeps values in row-major order', () {
      final values = Grid.parse(wikipediaSolution).toValues();
      expect(Grid.fromValues(values).toString(), wikipediaSolution);
    });
  });

  test('withValue returns a changed copy', () {
    final grid = Grid.parse(wikipediaPuzzle);
    final changed = grid.withValue(2, 4);
    expect(changed[2], 4);
    expect(grid[2], 0);
    expect(changed.withValue(2, 0), grid);
    expect(() => grid.withValue(81, 1), throwsRangeError);
    expect(() => grid.withValue(0, 10), throwsRangeError);
  });

  test('counts filled cells', () {
    expect(Grid.empty().filledCount, 0);
    expect(Grid.parse(wikipediaPuzzle).filledCount, 30);
    expect(Grid.parse(wikipediaSolution).filledCount, 81);
    expect(Grid.parse(wikipediaSolution).isFull, isTrue);
    expect(Grid.parse(wikipediaPuzzle).isFull, isFalse);
  });

  group('conflicts', () {
    test('a valid puzzle has none', () {
      final grid = Grid.parse(wikipediaPuzzle);
      expect(grid.hasConflicts, isFalse);
      expect(grid.conflicts, isEmpty);
    });

    test('detects a repeat in a row', () {
      // Row 0 already has a 5 at column 0; column 6 and box 2 have none.
      final grid = Grid.parse(wikipediaPuzzle).withValue(Units.cellAt(0, 6), 5);
      expect(grid.conflicts, {Units.cellAt(0, 0), Units.cellAt(0, 6)});
    });

    test('detects a repeat in a column', () {
      // Column 0 already has a 5 at row 0.
      final grid = Grid.parse(wikipediaPuzzle).withValue(Units.cellAt(8, 0), 5);
      expect(grid.conflicts, {Units.cellAt(0, 0), Units.cellAt(8, 0)});
    });

    test('detects a repeat in a box', () {
      // Box 0 already has an 8 at (2, 2); row 1 and column 1 have none.
      final grid = Grid.parse(wikipediaPuzzle).withValue(Units.cellAt(1, 1), 8);
      expect(grid.conflicts, {Units.cellAt(2, 2), Units.cellAt(1, 1)});
      expect(grid.hasConflictAt(Units.cellAt(1, 1)), isTrue);
    });

    test('empty cells never conflict', () {
      expect(Grid.empty().hasConflicts, isFalse);
    });
  });

  test('isSolved requires a full grid without conflicts', () {
    expect(Grid.parse(wikipediaSolution).isSolved, isTrue);
    expect(Grid.parse(wikipediaPuzzle).isSolved, isFalse);
    // Swap two digits in one row: still full, but columns now repeat.
    final swapped = Grid.parse(wikipediaSolution)
        .withValue(0, 3)
        .withValue(1, 5);
    expect(swapped.isFull, isTrue);
    expect(swapped.isSolved, isFalse);
  });

  test('equality compares cell values', () {
    expect(Grid.parse(wikipediaPuzzle), Grid.parse(wikipediaPuzzle));
    expect(
      Grid.parse(wikipediaPuzzle).hashCode,
      Grid.parse(wikipediaPuzzle).hashCode,
    );
    expect(Grid.parse(wikipediaPuzzle), isNot(Grid.parse(wikipediaSolution)));
  });
}
