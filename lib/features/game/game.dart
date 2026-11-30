import 'dart:typed_data';

import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/digit_mask.dart';
import 'package:sudoku/core/sudoku/grid.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/core/sudoku/units.dart';
import 'package:sudoku/services/json_fields.dart';

/// A cell's contents before a move changed it.
typedef CellSnapshot = ({int cell, int value, int notes});

/// Returns a random integer in `[0, max)`.
typedef NextInt = int Function(int max);

/// The state of one game: the puzzle and everything the player has done.
final class Game {
  /// Starts a new game of [puzzle].
  Game.start(this.puzzle)
    : _values = puzzle.givens.toValues(),
      _notes = Uint16List(Units.cellCount),
      _hinted = List.filled(Units.cellCount, false),
      _history = [],
      _earnedHints = 0;

  Game._restored(
    this.puzzle,
    this._values,
    this._notes,
    this._hinted,
    this._history,
    this._earnedHints,
  );

  /// Restores a game saved with [toJson].
  ///
  /// Throws a [FormatException] if [json] is malformed or inconsistent, for
  /// example when a given was changed or the game is already solved.
  factory Game.fromJson(Object? json) {
    final map = asJsonObject(json);
    if (map.intField('version') != _jsonVersion) {
      throw const FormatException('Unsupported saved game version');
    }
    final solution = Grid.parse(map.stringField('solution'));
    final givens = Grid.parse(map.stringField('givens'));
    final values = Grid.parse(map.stringField('values')).toValues();
    if (!solution.isSolved) throw const FormatException('Invalid solution');

    final hinted = List.filled(Units.cellCount, false);
    for (final item in map.listField('hinted')) {
      final cell = asJsonInt(item, min: 0, max: Units.cellCount - 1);
      if (hinted[cell]) throw const FormatException('Duplicate hinted cell');
      hinted[cell] = true;
    }

    for (var cell = 0; cell < Units.cellCount; cell++) {
      final given = givens[cell];
      final fixed = given != 0 || hinted[cell];
      final expected = given != 0 ? given : solution[cell];
      if (given != 0 && (given != solution[cell] || hinted[cell])) {
        throw FormatException('Invalid given at cell $cell');
      }
      if (fixed && values[cell] != expected) {
        throw FormatException('Fixed cell $cell was changed');
      }
    }

    final notesList = map.listField('notes');
    if (notesList.length != Units.cellCount) {
      throw const FormatException('Expected notes for every cell');
    }
    final notes = Uint16List.fromList([
      for (final item in notesList) asJsonInt(item, min: 0, max: DigitMask.all),
    ]);

    final history = <List<CellSnapshot>>[];
    for (final item in map.listField('history')) {
      final move = <CellSnapshot>[];
      for (final snapshot in asJsonList(item)) {
        final fields = asJsonList(snapshot);
        if (fields.length != 3) throw const FormatException('Bad snapshot');
        final cell = asJsonInt(fields[0], min: 0, max: Units.cellCount - 1);
        if (givens[cell] != 0 || hinted[cell]) {
          throw FormatException('History changes fixed cell $cell');
        }
        move.add((
          cell: cell,
          value: asJsonInt(fields[1], min: 0, max: 9),
          notes: asJsonInt(fields[2], min: 0, max: DigitMask.all),
        ));
      }
      if (move.isEmpty) throw const FormatException('Empty move');
      history.add(move);
    }

    // Saves from before rewarded videos have no earned hints.
    final earnedHints = map.containsKey('earnedHints')
        ? map.intField('earnedHints', min: 0, max: Units.cellCount)
        : 0;

    final game = Game._restored(
      Puzzle(
        givens: givens,
        solution: solution,
        difficulty: map.enumField('difficulty', Difficulty.values),
        seed: map.intField('seed'),
      ),
      values,
      notes,
      hinted,
      history,
      earnedHints,
    );
    if (game.hintsUsed > freeHints + earnedHints) {
      throw const FormatException('Too many hints used');
    }
    if (game.isSolved) throw const FormatException('Game already solved');
    return game;
  }

  static const int _jsonVersion = 1;

  /// Hints available in every game without watching an ad.
  static const int freeHints = 3;

  final Puzzle puzzle;

  final Uint8List _values;
  final Uint16List _notes;
  final List<bool> _hinted;

  /// Each move as the cells it changed, in their state before the move.
  final List<List<CellSnapshot>> _history;

  int _earnedHints;

  int _revision = 0;

  /// Increases with every change, so listeners can tell moves from other
  /// notifications.
  int get revision => _revision;

  /// Everything needed to restore this game with [Game.fromJson].
  Map<String, Object?> toJson() => {
    'version': _jsonVersion,
    'difficulty': puzzle.difficulty.name,
    'seed': puzzle.seed,
    'givens': puzzle.givens.toString(),
    'solution': puzzle.solution.toString(),
    'values': Grid.fromValues(_values).toString(),
    'notes': _notes.toList(),
    'hinted': [
      for (var cell = 0; cell < Units.cellCount; cell++)
        if (_hinted[cell]) cell,
    ],
    'earnedHints': _earnedHints,
    'history': [
      for (final move in _history)
        [
          for (final (:cell, :value, :notes) in move) [cell, value, notes],
        ],
    ],
  };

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

  int get hintsUsed => _hinted.where((hinted) => hinted).length;

  /// Hints earned by watching videos, on top of [freeHints].
  int get earnedHints => _earnedHints;

  int get hintsLeft => freeHints + _earnedHints - hintsUsed;

  /// Adds a hint earned by watching a video. It cannot be undone.
  void earnHint() {
    _earnedHints++;
    _revision++;
  }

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
    _revision++;
    return true;
  }

  /// Adds or removes the note [digit] in an empty [cell].
  bool toggleNote(int cell, int digit) {
    _checkDigit(digit);
    if (!isEditable(cell) || _values[cell] != 0) return false;
    _history.add([_snapshot(cell)]);
    _notes[cell] ^= DigitMask.of(digit);
    _revision++;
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
    _revision++;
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
    final bit = DigitMask.of(digit);
    for (final peer in Units.peers[cell]) {
      _notes[peer] &= ~bit;
    }
    // Forget earlier changes to this cell so undo cannot overwrite the hint.
    for (final move in _history) {
      move.removeWhere((snapshot) => snapshot.cell == cell);
    }
    _history.removeWhere((move) => move.isEmpty);
    _revision++;
    return cell;
  }

  /// Reverts the last move, including notes it removed automatically.
  bool undo() {
    if (_history.isEmpty) return false;
    for (final (:cell, :value, :notes) in _history.removeLast().reversed) {
      _values[cell] = value;
      _notes[cell] = notes;
    }
    _revision++;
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
