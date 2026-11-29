import 'dart:typed_data';

import 'package:sudoku/core/sudoku/digit_mask.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/core/sudoku/units.dart';

/// A cell's contents before a move changed it.
typedef CellSnapshot = ({int cell, int value, int notes});

/// Returns a random integer in `[0, max)`.
typedef NextInt = int Function(int max);

/// The state of one game: the puzzle and everything the player has done.
final class Game {
  /// Starts a new game of [puzzle].
  Game.start(this.puzzle) : _values = puzzle.givens.toValues();

  /// Hints available in every game without watching an ad.
  static const int freeHints = 3;

  final Puzzle puzzle;

  final Uint8List _values;
  final Uint16List _notes = Uint16List(Units.cellCount);
  final List<bool> _hinted = List.filled(Units.cellCount, false);
  int _hintsUsed = 0;

  /// Each move as the cells it changed, in their state before the move.
  final List<List<CellSnapshot>> _history = [];

  /// The digit in [cell], 0 if it is empty.
  int valueAt(int cell) => _values[cell];

  /// The notes in [cell] as a digit mask (see [DigitMask]).
  int notesAt(int cell) => _notes[cell];

  /// Whether [cell] was filled at the start.
  bool isGiven(int cell) => !puzzle.givens.isEmptyAt(cell);

  /// Whether [cell] was revealed by a hint.
  bool isHinted(int cell) => _hinted[cell];

  /// Whether the player may change [cell].
  bool isEditable(int cell) => !isGiven(cell) && !_hinted[cell];

  /// Whether [cell] holds a digit that differs from the solution.
  bool isWrong(int cell) =>
      _values[cell] != 0 && _values[cell] != puzzle.solution[cell];

  int get hintsUsed => _hintsUsed;

  int get hintsLeft => freeHints - _hintsUsed;

  /// Whether a hint may reveal [cell]: it is editable and empty or wrong.
  bool canHintAt(int cell) =>
      isEditable(cell) && (_values[cell] == 0 || isWrong(cell));

  /// Whether [erase] would change [cell].
  bool canErase(int cell) =>
      isEditable(cell) && (_values[cell] != 0 || _notes[cell] != 0);

  bool get canUndo => _history.isNotEmpty;

  /// Whether every cell holds its solution digit.
  bool get isSolved {
    for (var cell = 0; cell < Units.cellCount; cell++) {
      if (_values[cell] != puzzle.solution[cell]) return false;
    }
    return true;
  }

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

  /// Reveals the solution in [preferred] if a hint may go there, otherwise
  /// in a random empty or wrong cell picked with [nextInt].
  ///
  /// Hints cannot be undone. Returns the revealed cell, or `null` if no
  /// hints are left or no cell needs one.
  int? hint({required NextInt nextInt, int? preferred}) {
    if (hintsLeft <= 0) return null;
    final int cell;
    if (preferred != null && canHintAt(preferred)) {
      cell = preferred;
    } else {
      final options = [
        for (var c = 0; c < Units.cellCount; c++)
          if (canHintAt(c)) c,
      ];
      if (options.isEmpty) return null;
      cell = options[nextInt(options.length)];
    }

    final digit = puzzle.solution[cell];
    _values[cell] = digit;
    _notes[cell] = 0;
    _hinted[cell] = true;
    _hintsUsed++;
    final bit = DigitMask.of(digit);
    for (final peer in Units.peers[cell]) {
      _notes[peer] &= ~bit;
    }
    // Forget earlier changes to this cell so undo cannot overwrite the hint.
    for (final move in _history) {
      move.removeWhere((snapshot) => snapshot.cell == cell);
    }
    _history.removeWhere((move) => move.isEmpty);
    return cell;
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
