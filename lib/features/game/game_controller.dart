import 'package:flutter/foundation.dart';
import 'package:sudoku/features/game/game.dart';

/// Connects a [Game] to the UI: selection and player actions.
class GameController extends ChangeNotifier {
  GameController(this.game);

  final Game game;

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
}
