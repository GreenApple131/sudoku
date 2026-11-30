import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/game/new_game.dart';
import 'package:sudoku/features/game/saved_game_store.dart';
import 'package:sudoku/features/settings/settings_screen.dart';
import 'package:sudoku/features/stats/stats_screen.dart';
import 'package:sudoku/l10n/app_localizations.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const double _maxContentWidth = 360;

  void _continue(BuildContext context) {
    // Unreadable data is discarded by load(), which also hides this button.
    final saved = context.read<SavedGameStore>().load();
    if (saved == null) return;
    _open(context, GameScreen(game: saved.game, elapsed: saved.elapsed));
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen))
        .ignore();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasSavedGame = context.select<SavedGameStore, bool>(
      (store) => store.hasSavedGame,
    );
    final newGame = Text(l10n.newGame);
    void onNewGame() => startNewGame(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.appTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                  ),
                  const SizedBox(height: 48),
                  if (hasSavedGame) ...[
                    FilledButton(
                      key: const ValueKey('home-continue'),
                      onPressed: () => _continue(context),
                      child: Text(l10n.continueGame),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: onNewGame, child: newGame),
                  ] else
                    FilledButton(onPressed: onNewGame, child: newGame),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _open(context, const StatsScreen()),
                    child: Text(l10n.statistics),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _open(context, const SettingsScreen()),
                    child: Text(l10n.settings),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
