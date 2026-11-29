import 'dart:typed_data';

import 'package:sudoku/core/sudoku/digit_mask.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/core/sudoku/units.dart';

/// A cell's contents before a move changed it.
typedef CellSnapshot = ({int cell, int value, int notes});

/// The state of one game: the puzzle and everything the player has done.
final class Game {
  /// Starts a new game of [puzzle].
  Game.start(this.puzzle) : _values = puzzle.givens.toValues();

  final Puzzle puzzle;

  final Uint8List _values;
  final Uint16List _notes = Uint16List(Units.cellCount);

  /// Each move as the cells it changed, in their state before the move.
  final List<List<CellSnapshot>> _history = [];

  /// The digit in [cell], 0 if it is empty.
  int valueAt(int cell) => _values[cell];

  /// The notes in [cell] as a digit mask (see [DigitMask]).
  int notesAt(int cell) => _notes[cell];

  /// Whether [cell] was filled at the start.
  bool isGiven(int cell) => !puzzle.givens.isEmptyAt(cell);

  /// Whether the player may change [cell].
  bool isEditable(int cell) => !isGiven(cell);

  /// Whether [erase] would change [cell].
  bool canErase(int cell) =>
      isEditable(cell) && (_values[cell] != 0 || _notes[cell] != 0);

  bool get canUndo => _history.isNotEmpty;

  /// Puts [digit] into [cell] and removes the same note from the cell's
  /// row, column and box. Returns false if nothing changed.
  bool enter(int cell, int digit) {
    _checkDigit(digit);
    if (!isEditable(cell) || _values[cell] == digit) return false;
    final move = [_snapshot(cell)];
    _values[cell] = digit;
    _notes[cell] = 0;
    final bit = DigitMask.of(digit);
    for (final peer in Units.peers[cell]) {
      if (_notes[peer] & bit != 0) {
        move.add(_snapshot(peer));
        _notes[peer] &= ~bit;
      }
    }
    _history.add(move);
    return true;
  }

  /// Adds or removes the note [digit] in an empty [cell].
  bool toggleNote(int cell, int digit) {
    _checkDigit(digit);
    if (!isEditable(cell) || _values[cell] != 0) return false;
    _history.add([_snapshot(cell)]);
    _notes[cell] ^= DigitMask.of(digit);
    return true;
  }

  /// Clears the digit in [cell], or its notes if it has no digit.
  bool erase(int cell) {
    if (!canErase(cell)) return false;
    _history.add([_snapshot(cell)]);
    if (_values[cell] != 0) {
      _values[cell] = 0;
    } else {
      _notes[cell] = 0;
    }
    return true;
  }

  /// Reverts the last move, including notes it removed automatically.
  bool undo() {
    if (_history.isEmpty) return false;
    for (final (:cell, :value, :notes) in _history.removeLast().reversed) {
      _values[cell] = value;
      _notes[cell] = notes;
    }
    return true;
  }

  /// Number of cells currently showing [digit].
  int countOf(int digit) {
    var count = 0;
    for (var cell = 0; cell < Units.cellCount; cell++) {
      if (_values[cell] == digit) count++;
    }
    return count;
  }

  /// Whether [digit] appears on all nine cells it needs.
  bool isDigitComplete(int digit) => countOf(digit) >= Units.size;

  CellSnapshot _snapshot(int cell) =>
      (cell: cell, value: _values[cell], notes: _notes[cell]);

  static void _checkDigit(int digit) {
    if (digit < 1 || digit > 9) throw RangeError.range(digit, 1, 9, 'digit');
  }
}
