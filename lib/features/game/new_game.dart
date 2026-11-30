import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/game/puzzle_cache.dart';
import 'package:sudoku/features/game/saved_game_store.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/l10n/difficulty_label.dart';

/// Asks for a difficulty and opens a new game of it.
///
/// If an unfinished game is saved, first asks whether to replace it. With
/// [replace], the new game replaces the current route (used from a finished
/// game) instead of being pushed on top of it.
Future<void> startNewGame(BuildContext context, {bool replace = false}) async {
  if (context.read<SavedGameStore>().hasSavedGame) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const ReplaceGameDialog(),
    );
    if (confirmed != true || !context.mounted) return;
  }

  final difficulty = await showModalBottomSheet<Difficulty>(
    context: context,
    showDragHandle: true,
    // Lets the sheet grow past half the screen with a large system font.
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const DifficultySheet(),
  );
  if (difficulty == null || !context.mounted) return;

  // Usually ready at once; generated in the background otherwise.
  final puzzle = await context.read<PuzzleCache>().take(difficulty);
  if (!context.mounted) return;
  context.read<StatsStore>().recordStart(difficulty).ignore();
  final route = MaterialPageRoute<void>(
    builder: (_) => GameScreen(game: Game.start(puzzle)),
  );
  final navigator = Navigator.of(context);
  await (replace ? navigator.pushReplacement(route) : navigator.push(route));
}

/// Asks whether to drop the unfinished game; pops `true` to confirm.
class ReplaceGameDialog extends StatelessWidget {
  const ReplaceGameDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.replaceGameTitle),
      content: Text(l10n.replaceGameMessage),
      actions: [
        TextButton(
          key: const ValueKey('replace-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey('replace-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.newGame),
        ),
      ],
    );
  }
}

/// Bottom sheet listing the difficulty levels; pops the chosen one.
class DifficultySheet extends StatelessWidget {
  const DifficultySheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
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
      ),
    );
  }
}
