import 'dart:typed_data';

import 'package:sudoku/core/sudoku/digit_mask.dart';
import 'package:sudoku/core/sudoku/grid.dart';
import 'package:sudoku/core/sudoku/units.dart';

/// Returns a random integer in `[0, max)`.
typedef NextInt = int Function(int max);

/// Backtracking solver.
///
/// Tracks the digits used in each row, column and box as bitmasks and always
/// branches on the empty cell with the fewest candidates.
abstract final class Solver {
  /// Counts the solutions of [grid], stopping as soon as [limit] are found.
  ///
  /// A grid whose givens conflict has no solutions.
  static int countSolutions(Grid grid, {int limit = 2}) {
    if (limit < 1) throw RangeError.range(limit, 1, null, 'limit');
    final search = _Search(grid.toValues(), limit: limit);
    if (!search.start()) return 0;
    search.run();
    return search.count;
  }

  /// Whether [grid] has exactly one solution.
  static bool hasUniqueSolution(Grid grid) => countSolutions(grid) == 1;

  /// The first solution found, or `null` if [grid] has none.
  static Grid? solve(Grid grid) => _firstSolution(grid, null);

  /// A random solution of [grid], or `null` if it has none.
  ///
  /// Candidates are tried in an order drawn from [nextInt], so the same
  /// sequence of random numbers always gives the same solution.
  static Grid? randomSolution(Grid grid, NextInt nextInt) =>
      _firstSolution(grid, nextInt);

  static Grid? _firstSolution(Grid grid, NextInt? nextInt) {
    final search = _Search(grid.toValues(), limit: 1, nextInt: nextInt);
    if (!search.start()) return null;
    search.run();
    final solution = search.solution;
    return solution == null ? null : Grid.fromValues(solution);
  }
}

final class _Search {
  _Search(this._cells, {required this.limit, this.nextInt});

  final Uint8List _cells;
  final int limit;
  final NextInt? nextInt;

  final Uint16List _rowUsed = Uint16List(Units.size);
  final Uint16List _colUsed = Uint16List(Units.size);
  final Uint16List _boxUsed = Uint16List(Units.size);

  int count = 0;
  Uint8List? solution;

  /// Records the givens; returns false if any of them conflict.
  bool start() {
    for (var cell = 0; cell < Units.cellCount; cell++) {
      final digit = _cells[cell];
      if (digit == 0) continue;
      final bit = DigitMask.of(digit);
      final row = Units.rowOf[cell];
      final col = Units.colOf[cell];
      final box = Units.boxOf[cell];
      if ((_rowUsed[row] | _colUsed[col] | _boxUsed[box]) & bit != 0) {
        return false;
      }
      _rowUsed[row] |= bit;
      _colUsed[col] |= bit;
      _boxUsed[box] |= bit;
    }
    return true;
  }

  void run() {
    var best = -1;
    var bestCandidates = 0;
    var bestCount = 10;
    for (var cell = 0; cell < Units.cellCount; cell++) {
      if (_cells[cell] != 0) continue;
      final candidates = _candidatesOf(cell);
      final candidateCount = DigitMask.count(candidates);
      if (candidateCount == 0) return;
      if (candidateCount < bestCount) {
        best = cell;
        bestCandidates = candidates;
        bestCount = candidateCount;
        if (candidateCount == 1) break;
      }
    }

    if (best == -1) {
      count++;
      solution ??= Uint8List.fromList(_cells);
      return;
    }

    final digits = DigitMask.digits(bestCandidates);
    final random = nextInt;
    if (random != null) _shuffle(digits, random);

    final row = Units.rowOf[best];
    final col = Units.colOf[best];
    final box = Units.boxOf[best];
    for (final digit in digits) {
      final bit = DigitMask.of(digit);
      _cells[best] = digit;
      _rowUsed[row] |= bit;
      _colUsed[col] |= bit;
      _boxUsed[box] |= bit;
      run();
      _cells[best] = 0;
      _rowUsed[row] &= ~bit;
      _colUsed[col] &= ~bit;
      _boxUsed[box] &= ~bit;
      if (count >= limit) return;
    }
  }

  int _candidatesOf(int cell) =>
      ~(_rowUsed[Units.rowOf[cell]] |
          _colUsed[Units.colOf[cell]] |
          _boxUsed[Units.boxOf[cell]]) &
      DigitMask.all;

  static void _shuffle(List<int> list, NextInt nextInt) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
  }
}
