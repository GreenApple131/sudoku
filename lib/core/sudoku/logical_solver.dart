import 'dart:typed_data';

import 'package:sudoku/core/sudoku/digit_mask.dart';
import 'package:sudoku/core/sudoku/grid.dart';
import 'package:sudoku/core/sudoku/units.dart';

/// Groups of solving techniques, from simplest to hardest.
enum TechniqueTier {
  /// Naked and hidden singles are enough.
  singles,

  /// Also needs locked candidates or naked pairs.
  intermediate,

  /// The implemented techniques are not enough.
  beyond,
}

/// Solves a puzzle the way a person would, using only naked singles,
/// hidden singles, locked candidates and naked pairs.
///
/// Singles are always tried first; the other techniques are used only when
/// singles are stuck. [solve] reports the hardest tier that was needed.
final class LogicalSolver {
  /// Starts from [puzzle], with candidates derived from its givens.
  LogicalSolver(Grid puzzle)
    : values = puzzle.toValues(),
      candidates = Uint16List(Units.cellCount) {
    for (var cell = 0; cell < Units.cellCount; cell++) {
      if (values[cell] != 0) continue;
      var mask = DigitMask.all;
      for (final peer in Units.peers[cell]) {
        final digit = values[peer];
        if (digit != 0) mask &= ~DigitMask.of(digit);
      }
      candidates[cell] = mask;
    }
  }

  /// Starts from an explicit state, e.g. one prepared by a test.
  ///
  /// [candidates] are digit masks (see [DigitMask]); filled cells should
  /// have none.
  LogicalSolver.fromState({
    required List<int> values,
    required List<int> candidates,
  }) : values = Uint8List.fromList(values),
       candidates = Uint16List.fromList(candidates) {
    if (values.length != Units.cellCount ||
        candidates.length != Units.cellCount) {
      throw ArgumentError('Expected ${Units.cellCount} cells.');
    }
  }

  /// Cell values, 0 for unsolved cells.
  final Uint8List values;

  /// Remaining candidates of each cell as digit masks; 0 for filled cells.
  final Uint16List candidates;

  bool get isSolved => !values.contains(0);

  /// Whether some unsolved cell has no candidates left.
  bool get hasContradiction {
    for (var cell = 0; cell < Units.cellCount; cell++) {
      if (values[cell] == 0 && candidates[cell] == 0) return true;
    }
    return false;
  }

  /// The current values as a grid.
  Grid get grid => Grid.fromValues(values);

  /// Applies techniques until the puzzle is solved or nothing applies.
  ///
  /// Returns the hardest tier needed, or [TechniqueTier.beyond] if the
  /// puzzle could not be finished. Throws a [StateError] if the puzzle turns
  /// out to have no solution.
  TechniqueTier solve() {
    var tier = TechniqueTier.singles;
    while (!isSolved) {
      if (applyNakedSingles() || applyHiddenSingles()) continue;
      if (applyLockedCandidates() || applyNakedPairs()) {
        tier = TechniqueTier.intermediate;
        continue;
      }
      if (hasContradiction) {
        throw StateError('The puzzle has no solution.');
      }
      return TechniqueTier.beyond;
    }
    return tier;
  }

  /// Sets [cell] to [digit] and removes [digit] from the peers' candidates.
  void place(int cell, int digit) {
    values[cell] = digit;
    candidates[cell] = 0;
    final keep = ~DigitMask.of(digit);
    for (final peer in Units.peers[cell]) {
      candidates[peer] &= keep;
    }
  }

  /// Fills every cell that has a single candidate.
  bool applyNakedSingles() {
    var progress = false;
    for (var cell = 0; cell < Units.cellCount; cell++) {
      final mask = candidates[cell];
      if (values[cell] == 0 && DigitMask.count(mask) == 1) {
        place(cell, DigitMask.first(mask));
        progress = true;
      }
    }
    return progress;
  }

  /// Fills cells that are the only place for a digit within a unit.
  bool applyHiddenSingles() {
    var progress = false;
    for (final unit in Units.all) {
      var once = 0;
      var twice = 0;
      for (final cell in unit) {
        final mask = candidates[cell];
        twice |= once & mask;
        once |= mask;
      }
      var unique = once & ~twice;
      while (unique != 0) {
        final bit = unique & -unique;
        unique ^= bit;
        for (final cell in unit) {
          // A placement earlier in this loop may have taken the candidate.
          if (candidates[cell] & bit != 0) {
            place(cell, DigitMask.first(bit));
            progress = true;
            break;
          }
        }
      }
    }
    return progress;
  }

  /// Pointing: if a digit within a box is confined to one row or column,
  /// it is removed from the rest of that line. Claiming: if a digit within
  /// a row or column is confined to one box, it is removed from the rest of
  /// that box.
  bool applyLockedCandidates() {
    var progress = false;
    for (var digit = 1; digit <= 9; digit++) {
      final bit = DigitMask.of(digit);

      for (var box = 0; box < Units.size; box++) {
        var rows = 0;
        var cols = 0;
        for (final cell in Units.boxes[box]) {
          if (candidates[cell] & bit == 0) continue;
          rows |= 1 << Units.rowOf[cell];
          cols |= 1 << Units.colOf[cell];
        }
        if (_isSingleBit(rows)) {
          final line = Units.rows[_bitIndex(rows)];
          progress |= _eliminate(bit, line, (cell) => Units.boxOf[cell] != box);
        }
        if (_isSingleBit(cols)) {
          final line = Units.cols[_bitIndex(cols)];
          progress |= _eliminate(bit, line, (cell) => Units.boxOf[cell] != box);
        }
      }

      for (var index = 0; index < Units.size; index++) {
        progress |= _claim(
          bit,
          Units.rows[index],
          (c) => Units.rowOf[c] != index,
        );
        progress |= _claim(
          bit,
          Units.cols[index],
          (c) => Units.colOf[c] != index,
        );
      }
    }
    return progress;
  }

  /// If two cells of a unit share the same two candidates, those digits are
  /// removed from the other cells of the unit.
  bool applyNakedPairs() {
    var progress = false;
    for (final unit in Units.all) {
      for (var i = 0; i < unit.length; i++) {
        final first = unit[i];
        final pair = candidates[first];
        if (DigitMask.count(pair) != 2) continue;
        for (var j = i + 1; j < unit.length; j++) {
          final second = unit[j];
          if (candidates[second] != pair) continue;
          progress |= _eliminate(
            pair,
            unit,
            (cell) => cell != first && cell != second,
          );
        }
      }
    }
    return progress;
  }

  /// Claiming for one [line]: if [bit] fits only one box there, removes it
  /// from that box's cells for which [outsideLine] holds.
  bool _claim(int bit, List<int> line, bool Function(int cell) outsideLine) {
    var boxes = 0;
    for (final cell in line) {
      if (candidates[cell] & bit != 0) boxes |= 1 << Units.boxOf[cell];
    }
    if (!_isSingleBit(boxes)) return false;
    return _eliminate(bit, Units.boxes[_bitIndex(boxes)], outsideLine);
  }

  /// Removes the digits in [mask] from the [cells] for which [where] holds.
  bool _eliminate(int mask, List<int> cells, bool Function(int cell) where) {
    var progress = false;
    for (final cell in cells) {
      if (candidates[cell] & mask != 0 && where(cell)) {
        candidates[cell] &= ~mask;
        progress = true;
      }
    }
    return progress;
  }

  static bool _isSingleBit(int mask) => mask != 0 && mask & (mask - 1) == 0;

  static int _bitIndex(int singleBit) => DigitMask.first(singleBit) - 1;
}
