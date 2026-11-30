import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sudoku/features/game/game.dart';

/// Returns a monotonic timestamp, such as [Stopwatch.elapsed].
typedef Clock = Duration Function();

final Stopwatch _monotonic = Stopwatch()..start();
Duration _monotonicNow() => _monotonic.elapsed;

/// Connects a [Game] to the UI: selection, player actions and the timer.
///
/// The timer starts paused; the screen resumes it while the app is in the
/// foreground.
class GameController extends ChangeNotifier {
  GameController(
    this.game, {
    Random? random,
    Clock? clock,
    Duration elapsed = Duration.zero,
  }) : _random = random ?? Random(),
       _clock = clock ?? _monotonicNow,
       _elapsedBefore = elapsed;

  final Game game;
  final Random _random;
  final Clock _clock;

  /// Time played before the timer was last resumed.
  Duration _elapsedBefore;

  /// When the timer was last resumed; `null` while it is paused.
  Duration? _resumedAt;

  int? _selected;
  bool _notesMode = false;

  /// The selected cell, if any.
  int? get selected => _selected;

  /// Time played so far, excluding time spent paused.
  Duration get elapsed {
    final resumedAt = _resumedAt;
    return resumedAt == null
        ? _elapsedBefore
        : _elapsedBefore + (_clock() - resumedAt);
  }

  bool get isTimerRunning => _resumedAt != null;

  /// Whether the puzzle is solved; the game then accepts no more moves.
  bool get isWon => game.isSolved;

  /// Starts or continues the timer, unless the game is won.
  void resumeTimer() {
    if (isWon) return;
    _resumedAt ??= _clock();
  }

  /// Stops the timer, keeping the time played so far.
  void pauseTimer() {
    _elapsedBefore = elapsed;
    _resumedAt = null;
  }

  /// Whether digits are entered as notes.
  bool get notesMode => _notesMode;

  bool get canErase {
    final cell = _selected;
    return !isWon && cell != null && game.canErase(cell);
  }

  bool get canUndo => !isWon && game.canUndo;

  bool get canHint => !isWon && game.hintsLeft > 0;

  /// Whether the next hint takes a video: every hint so far is used up.
  bool get needsVideoForHint => !isWon && game.hintsLeft == 0;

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
    if (cell == null || isWon) return;
    final changed = _notesMode
        ? game.toggleNote(cell, digit)
        : game.enter(cell, digit);
    if (changed) _afterMove();
  }

  void erase() {
    final cell = _selected;
    if (cell != null && canErase && game.erase(cell)) _afterMove();
  }

  void undo() {
    if (canUndo && game.undo()) _afterMove();
  }

  /// Reveals the selected cell, or a random one, and selects it.
  void hint() {
    if (!canHint) return;
    final cell = game.hint(nextInt: _random.nextInt, preferred: _selected);
    if (cell == null) return;
    _selected = cell;
    _afterMove();
  }

  /// Credits a hint earned with a video and reveals it right away, as the
  /// player asked for a hint.
  void earnHint() {
    if (isWon) return;
    game.earnHint();
    final cell = game.hint(nextInt: _random.nextInt, preferred: _selected);
    if (cell != null) _selected = cell;
    _afterMove();
  }

  void _afterMove() {
    if (isWon) pauseTimer();
    notifyListeners();
  }
}
