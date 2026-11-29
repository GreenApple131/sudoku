import 'package:flutter/foundation.dart';
import 'package:sudoku/features/game/game.dart';

/// Connects a [Game] to the UI: selection and player actions.
class GameController extends ChangeNotifier {
  GameController(this.game);

  final Game game;

  int? _selected;

  /// The selected cell, if any.
  int? get selected => _selected;

  void select(int cell) {
    if (_selected == cell) return;
    _selected = cell;
    notifyListeners();
  }

  /// Puts [digit] into the selected cell.
  void enterDigit(int digit) {
    final cell = _selected;
    if (cell == null) return;
    if (game.enter(cell, digit)) notifyListeners();
  }
}
