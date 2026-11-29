import 'dart:typed_data';

import 'package:sudoku/core/sudoku/units.dart';

/// An immutable 9×9 sudoku grid.
///
/// Each cell holds a digit 1–9, or 0 when it is empty. Cells are indexed
/// 0..80 in row-major order (see [Units]).
final class Grid {
  Grid._(this._cells);

  /// A grid with every cell empty.
  factory Grid.empty() => Grid._(Uint8List(Units.cellCount));

  /// A grid from 81 values in row-major order, 0 meaning empty.
  factory Grid.fromValues(Iterable<int> values) {
    final list = values.toList(growable: false);
    if (list.length != Units.cellCount) {
      throw ArgumentError.value(
        list.length,
        'values',
        'expected ${Units.cellCount} values',
      );
    }
    for (final value in list) {
      _checkValue(value);
    }
    return Grid._(Uint8List.fromList(list));
  }

  /// Parses 81 cells written row by row: digits 1–9, and `0` or `.` for
  /// empty cells. Whitespace is ignored.
  factory Grid.parse(String text) {
    final values = <int>[];
    for (final char in text.split('')) {
      if (char.trim().isEmpty) continue;
      if (char == '.' || char == '0') {
        values.add(0);
        continue;
      }
      final digit = int.tryParse(char);
      if (digit == null) {
        throw FormatException('Unexpected character', text, values.length);
      }
      values.add(digit);
    }
    if (values.length != Units.cellCount) {
      throw FormatException(
        'Expected ${Units.cellCount} cells, found ${values.length}',
        text,
      );
    }
    return Grid._(Uint8List.fromList(values));
  }

  final Uint8List _cells;

  /// The value of [cell], 0 if it is empty.
  int operator [](int cell) => _cells[cell];

  /// The value at [row] and [col], 0 if the cell is empty.
  int valueAt(int row, int col) => _cells[Units.cellAt(row, col)];

  bool isEmptyAt(int cell) => _cells[cell] == 0;

  /// Number of filled cells.
  int get filledCount => _cells.where((value) => value != 0).length;

  bool get isFull => !_cells.contains(0);

  /// A copy of this grid with [cell] set to [value] (0 clears it).
  Grid withValue(int cell, int value) {
    RangeError.checkValidIndex(cell, _cells, 'cell');
    _checkValue(value);
    return Grid._(Uint8List.fromList(_cells)..[cell] = value);
  }

  /// A copy of the cell values in row-major order.
  Uint8List toValues() => Uint8List.fromList(_cells);

  /// Whether [cell] holds a digit that also appears in one of its peers.
  bool hasConflictAt(int cell) {
    final value = _cells[cell];
    if (value == 0) return false;
    for (final peer in Units.peers[cell]) {
      if (_cells[peer] == value) return true;
    }
    return false;
  }

  /// All cells whose digit repeats in their row, column or box.
  Set<int> get conflicts => {
    for (var cell = 0; cell < Units.cellCount; cell++)
      if (hasConflictAt(cell)) cell,
  };

  bool get hasConflicts {
    for (var cell = 0; cell < Units.cellCount; cell++) {
      if (hasConflictAt(cell)) return true;
    }
    return false;
  }

  /// Whether every cell is filled and no digit repeats in a unit.
  bool get isSolved => isFull && !hasConflicts;

  static void _checkValue(int value) {
    if (value < 0 || value > 9) {
      throw RangeError.range(value, 0, 9, 'value');
    }
  }

  /// The grid as 81 characters, `.` for empty cells.
  @override
  String toString() =>
      _cells.map((value) => value == 0 ? '.' : '$value').join();

  @override
  bool operator ==(Object other) {
    if (other is! Grid) return false;
    for (var cell = 0; cell < Units.cellCount; cell++) {
      if (_cells[cell] != other._cells[cell]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_cells);
}
