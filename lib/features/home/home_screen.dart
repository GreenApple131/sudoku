import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/game/new_game.dart';
import 'package:sudoku/features/settings/settings_screen.dart';
import 'package:sudoku/features/stats/stats_screen.dart';
import 'package:sudoku/l10n/app_localizations.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const double _maxContentWidth = 360;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen))
        .ignore();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
                  Text(
                    l10n.appTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 48),
                  FilledButton(
                    onPressed: () => startNewGame(context),
                    child: Text(l10n.newGame),
                  ),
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
