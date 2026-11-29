import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/features/game/widgets/action_bar.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/game/widgets/number_pad.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/l10n/difficulty_label.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({required this.game, super.key});

  final Game game;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GameController(game),
      child: const _GameView(),
    );
  }
}

class _GameView extends StatelessWidget {
  const _GameView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final game = context.read<GameController>().game;
    return Scaffold(
      appBar: AppBar(title: Text(game.puzzle.difficulty.label(l10n))),
      body: const SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: Center(child: Board()),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: ActionBar(),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(8, 8, 8, 16),
              child: NumberPad(),
            ),
          ],
        ),
      ),
    );
  }
}
