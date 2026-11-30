import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/generator.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';

/// Creates a puzzle of `difficulty` from `seed`.
typedef GeneratePuzzle = Future<Puzzle> Function(
  Difficulty difficulty,
  int seed,
);

/// Generates a puzzle in a background isolate, so the UI never stalls.
Future<Puzzle> generateInBackground(Difficulty difficulty, int seed) =>
    Isolate.run(
      () => Generator.generate(difficulty, seed: seed),
      debugName: 'generate ${difficulty.name}',
    );

/// Keeps one puzzle of every difficulty ready, so a new game opens at once.
///
/// [fill] prepares all levels in the background; [take] hands out a ready
/// puzzle and starts preparing the next one of the same level.
class PuzzleCache {
  PuzzleCache({this._generate = generateInBackground, Random? random})
    : _random = random ?? Random();

  final GeneratePuzzle _generate;
  final Random _random;
  final Map<Difficulty, Puzzle> _ready = {};
  final Map<Difficulty, Future<void>> _pending = {};

  /// Seeds cover the whole 32-bit range of the generator's random source.
  static const int _seedLimit = 1 << 32;

  /// Whether a puzzle of [difficulty] can be taken without waiting.
  bool isReady(Difficulty difficulty) => _ready.containsKey(difficulty);

  /// Prepares a puzzle for every level that has none, one level at a time
  /// so that the background work does not compete for every core.
  Future<void> fill() async {
    for (final difficulty in Difficulty.values) {
      try {
        await _refill(difficulty);
      } on Object {
        // Left empty; take() generates on demand.
      }
    }
  }

  /// Returns a new puzzle of [difficulty] and starts preparing the next.
  ///
  /// Waits for the puzzle being prepared if none is ready yet.
  Future<Puzzle> take(Difficulty difficulty) async {
    Puzzle? puzzle;
    try {
      puzzle = _ready.remove(difficulty);
      while (puzzle == null) {
        await _refill(difficulty);
        puzzle = _ready.remove(difficulty);
      }
    } on Object {
      // A failed background isolate must not stop the player from playing.
      puzzle = Generator.generate(difficulty, seed: _nextSeed());
    }
    _refill(difficulty).ignore();
    return puzzle;
  }

  /// Generates a puzzle of [difficulty] unless one is ready or on its way.
  Future<void> _refill(Difficulty difficulty) {
    if (_ready.containsKey(difficulty)) return Future.value();
    return _pending[difficulty] ??= _generate(difficulty, _nextSeed())
        .then((puzzle) => _ready[difficulty] = puzzle)
        // A block body: returning the removed future, which is this very
        // future, would make it wait for itself.
        .whenComplete(() {
          _pending.remove(difficulty);
        });
  }

  int _nextSeed() => _random.nextInt(_seedLimit);
}
