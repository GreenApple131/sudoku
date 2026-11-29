import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sudoku/features/game/game.dart';

/// Connects a [Game] to the UI: selection and player actions.
class GameController extends ChangeNotifier {
  GameController(this.game, {Random? random}) : _random = random ?? Random();

  final Game game;
  final Random _random;

  int? _selected;
  bool _notesMode = false;

  /// The selected cell, if any.
  int? get selected => _selected;

  /// Whether digits are entered as notes.
  bool get notesMode => _notesMode;

  bool get canErase {
    final cell = _selected;
    return cell != null && game.canErase(cell);
  }

  bool get canUndo => game.canUndo;

  bool get canHint => game.hintsLeft > 0;

  void select(int cell) {
    if (_selected == cell) return;
    _selected = cell;
    notifyListeners();
  }

  void toggleNotesMode() {
    _notesMode = !_notesMode;
    notifyListeners();
  }

  /// Puts [digit] into the selected cell, as a note in notes mode.
  void enterDigit(int digit) {
    final cell = _selected;
    if (cell == null) return;
    final changed = _notesMode
        ? game.toggleNote(cell, digit)
        : game.enter(cell, digit);
    if (changed) notifyListeners();
  }

  void erase() {
    final cell = _selected;
    if (cell != null && game.erase(cell)) notifyListeners();
  }

  void undo() {
    if (game.undo()) notifyListeners();
  }

  /// Reveals the selected cell, or a random one, and selects it.
  void hint() {
    final cell = game.hint(nextInt: _random.nextInt, preferred: _selected);
    if (cell == null) return;
    _selected = cell;
    notifyListeners();
  }
}
