import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/saved_game_store.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/services/storage_keys.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/puzzles.dart';

/// A valid saved game as decoded JSON.
Map<String, Object?> validSave() {
  final game = Game.start(wikipedia())
    ..toggleNote(3, 1)
    ..enter(firstEmptyCell, 4)
    ..hint(nextInt: (_) => 0, preferred: 40);
  return {'game': game.toJson(), 'elapsedMs': 1000};
}

Map<String, Object?> gameOf(Map<String, Object?> save) =>
    save['game']! as Map<String, Object?>;

/// Loads [raw] as the stored saved game.
({SavedGameStore store, MemoryKeyValueStore memory}) storeWith(String raw) {
  final memory = MemoryKeyValueStore({StorageKeys.savedGame: raw});
  return (store: SavedGameStore(memory), memory: memory);
}

void expectDiscarded(String raw) {
  final (:store, :memory) = storeWith(raw);
  expect(store.hasSavedGame, isFalse, reason: raw);
  expect(store.load(), isNull);
  expect(memory.values.containsKey(StorageKeys.savedGame), isFalse);
}

void main() {
  test('the valid save used below loads', () {
    expect(storeWith(jsonEncode(validSave())).store.load(), isNotNull);
  });

  test('text that is not a saved game is discarded', () {
    for (final raw in ['', 'garbage', '{', '[]', 'null', '42', '"x"', '{}']) {
      expectDiscarded(raw);
    }
  });

  group('broken fields are discarded', () {
    final cases = <String, void Function(Map<String, Object?> save)>{
      'missing game': (save) => save.remove('game'),
      'game is a list': (save) => save['game'] = <Object?>[],
      'negative time': (save) => save['elapsedMs'] = -1,
      'time is text': (save) => save['elapsedMs'] = '1000',
      'unknown version': (save) => gameOf(save)['version'] = 99,
      'unknown level': (save) => gameOf(save)['difficulty'] = 'insane',
      'short givens': (save) => gameOf(save)['givens'] = '123',
      'letters in values': (save) => gameOf(save)['values'] = 'x' * 81,
      'invalid solution': (save) => gameOf(save)['solution'] = '1' * 81,
      'changed given': (save) {
        final values = gameOf(save)['values']! as String;
        gameOf(save)['values'] = '1${values.substring(1)}';
      },
      'given that differs from the solution': (save) {
        final givens = gameOf(save)['givens']! as String;
        gameOf(save)['givens'] = '1${givens.substring(1)}';
      },
      'hinted given': (save) => gameOf(save)['hinted'] = [0],
      'hinted cell without its digit': (save) =>
          gameOf(save)['hinted'] = [firstEmptyCell + 1],
      'duplicate hint': (save) => gameOf(save)['hinted'] = [40, 40],
      'hint outside the board': (save) => gameOf(save)['hinted'] = [81],
      'negative earned hints': (save) => gameOf(save)['earnedHints'] = -1,
      'earned hints are text': (save) => gameOf(save)['earnedHints'] = '1',
      'earned hints are null': (save) => gameOf(save)['earnedHints'] = null,
      'more earned hints than cells': (save) =>
          gameOf(save)['earnedHints'] = 82,
      'too few notes': (save) => gameOf(save)['notes'] = [0, 0],
      'note mask too large': (save) =>
          gameOf(save)['notes'] = List.filled(81, 1024),
      'history on a given': (save) => gameOf(save)['history'] = [
        [
          [0, 0, 0],
        ],
      ],
      'empty move': (save) => gameOf(save)['history'] = [<Object?>[]],
      'short snapshot': (save) => gameOf(save)['history'] = [
        [
          [firstEmptyCell, 0],
        ],
      ],
      'history is a map': (save) => gameOf(save)['history'] = {'a': 1},
    };
    for (final MapEntry(key: name, value: breakIt) in cases.entries) {
      test(name, () {
        final save = validSave();
        breakIt(save);
        expectDiscarded(jsonEncode(save));
      });
    }
  });

  test('more hints than free and earned ones are discarded', () {
    final game = Game.start(wikipedia());
    for (var i = 0; i < 4; i++) {
      if (game.hintsLeft == 0) game.earnHint();
      game.hint(nextInt: (_) => 0);
    }
    final json = game.toJson();
    final valid = jsonEncode({'game': json, 'elapsedMs': 0});
    expect(storeWith(valid).store.load(), isNotNull);

    json['earnedHints'] = 0;
    expectDiscarded(jsonEncode({'game': json, 'elapsedMs': 0}));
  });

  test('a solved game is discarded', () {
    final game = Game.start(almostSolved());
    final json = game.toJson()..['values'] = game.puzzle.solution.toString();
    expectDiscarded(jsonEncode({'game': json, 'elapsedMs': 0}));
  });

  test('random damage never throws', () {
    // Mutate random fields of a valid save in random ways; loading must
    // either succeed or discard the data, never throw.
    final random = Random(7);
    final junk = <Object?>[
      null,
      -1,
      0,
      81,
      1 << 40,
      'x',
      '',
      true,
      <Object?>[],
      <String, Object?>{},
    ];
    var discarded = 0;
    for (var i = 0; i < 500; i++) {
      // Decoded JSON, like data read from storage, has untyped lists.
      final save = jsonDecode(jsonEncode(validSave())) as Map<String, Object?>;
      final game = gameOf(save);
      final key = game.keys.elementAt(random.nextInt(game.keys.length));
      final value = game[key];
      if (value is List<Object?> && value.isNotEmpty && random.nextBool()) {
        value[random.nextInt(value.length)] = junk[random.nextInt(junk.length)];
      } else {
        game[key] = junk[random.nextInt(junk.length)];
      }
      final (:store, memory: _) = storeWith(jsonEncode(save));
      if (store.load() == null) discarded++;
    }
    expect(discarded, greaterThan(400));
  });

  testWidgets('the app starts normally over a corrupt save', (tester) async {
    final memory = MemoryKeyValueStore({StorageKeys.savedGame: '{"game":1}'});
    await pumpApp(tester, store: memory);
    expect(tester.takeException(), isNull);
    expect(find.text('New game'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
  });
}
