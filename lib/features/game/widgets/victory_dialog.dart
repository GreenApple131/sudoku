import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/features/game/widgets/game_timer.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/l10n/difficulty_label.dart';

/// Shown when the puzzle is solved: level, play time and a new game button.
class VictoryDialog extends StatelessWidget {
  const VictoryDialog({
    required this.difficulty,
    required this.time,
    required this.onNewGame,
    super.key,
  });

  final Difficulty difficulty;
  final Duration time;
  final VoidCallback onNewGame;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      icon: const Icon(Icons.emoji_events_outlined),
      title: Text(l10n.solvedTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(difficulty.label(l10n), style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            l10n.solvedTime(formatPlayTime(time)),
            style: textTheme.bodyLarge,
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          key: const ValueKey('victory-new-game'),
          onPressed: onNewGame,
          child: Text(l10n.newGame),
        ),
      ],
    );
  }
}
