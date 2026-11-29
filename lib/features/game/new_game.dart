import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/generator.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/l10n/difficulty_label.dart';

final Random _seeds = Random();

/// Asks for a difficulty and opens a new game of it.
///
/// With [replace], the new game replaces the current route (used from a
/// finished game) instead of being pushed on top of it.
Future<void> startNewGame(BuildContext context, {bool replace = false}) async {
  final difficulty = await showModalBottomSheet<Difficulty>(
    context: context,
    showDragHandle: true,
    builder: (_) => const DifficultySheet(),
  );
  if (difficulty == null || !context.mounted) return;

  final puzzle = Generator.generate(difficulty, seed: _seeds.nextInt(1 << 32));
  final route = MaterialPageRoute<void>(
    builder: (_) => GameScreen(game: Game.start(puzzle)),
  );
  final navigator = Navigator.of(context);
  await (replace ? navigator.pushReplacement(route) : navigator.push(route));
}

/// Bottom sheet listing the difficulty levels; pops the chosen one.
class DifficultySheet extends StatelessWidget {
  const DifficultySheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l10n.chooseDifficulty,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final difficulty in Difficulty.values)
            ListTile(
              title: Text(difficulty.label(l10n)),
              onTap: () => Navigator.of(context).pop(difficulty),
            ),
        ],
      ),
    );
  }
}
