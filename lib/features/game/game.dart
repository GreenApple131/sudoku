import 'dart:typed_data';

import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/core/sudoku/units.dart';

/// The state of one game: the puzzle and everything the player has done.
final class Game {
  /// Starts a new game of [puzzle].
  Game.start(this.puzzle) : _values = puzzle.givens.toValues();

  final Puzzle puzzle;

  final Uint8List _values;

  /// The digit in [cell], 0 if it is empty.
  int valueAt(int cell) => _values[cell];

  /// Whether [cell] was filled at the start.
  bool isGiven(int cell) => !puzzle.givens.isEmptyAt(cell);

  /// Number of cells currently showing [digit].
  int countOf(int digit) {
    var count = 0;
    for (var cell = 0; cell < Units.cellCount; cell++) {
      if (_values[cell] == digit) count++;
    }
    return count;
  }
}
