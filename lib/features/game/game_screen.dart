import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/features/game/new_game.dart';
import 'package:sudoku/features/game/widgets/action_bar.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/game/widgets/game_timer.dart';
import 'package:sudoku/features/game/widgets/number_pad.dart';
import 'package:sudoku/features/game/widgets/victory_dialog.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/l10n/difficulty_label.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({
    required this.game,
    this.showErrors = true,
    this.clock,
    super.key,
  });

  final Game game;

  /// Whether wrong digits are marked on the board.
  final bool showErrors;

  /// Time source for the timer; tests replace it.
  final Clock? clock;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GameController(game, clock: clock),
      child: _GameView(showErrors: showErrors),
    );
  }
}

class _GameView extends StatefulWidget {
  const _GameView({required this.showErrors});

  final bool showErrors;

  @override
  State<_GameView> createState() => _GameViewState();
}

class _GameViewState extends State<_GameView> {
  late final GameController _controller = context.read<GameController>();
  late final AppLifecycleListener _lifecycle;
  bool _victoryShown = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onGameChanged);
    // The timer runs only while the app is in the foreground.
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycleChange);
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) {
      _controller.resumeTimer();
    }
  }

  void _onLifecycleChange(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.resumeTimer();
    } else {
      _controller.pauseTimer();
    }
  }

  void _onGameChanged() {
    if (!_controller.isWon || _victoryShown) return;
    _victoryShown = true;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => VictoryDialog(
        difficulty: _controller.game.puzzle.difficulty,
        time: _controller.elapsed,
        onNewGame: () {
          Navigator.of(dialogContext).pop();
          startNewGame(context, replace: true);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onGameChanged);
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_controller.game.puzzle.difficulty.label(l10n)),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 16), child: GameTimer()),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Center(child: Board(showErrors: widget.showErrors)),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: ActionBar(),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 8, 8, 16),
              child: NumberPad(),
            ),
          ],
        ),
      ),
    );
  }
}
