import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/features/game/new_game.dart';
import 'package:sudoku/features/game/saved_game_store.dart';
import 'package:sudoku/features/game/widgets/action_bar.dart';
import 'package:sudoku/features/game/widgets/ad_banner.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/game/widgets/game_timer.dart';
import 'package:sudoku/features/game/widgets/number_pad.dart';
import 'package:sudoku/features/game/widgets/victory_dialog.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/l10n/difficulty_label.dart';
import 'package:sudoku/services/ads/ad_service.dart';

/// Plays [game], saving it after every move, when the app goes to the
/// background and when the screen is left.
class GameScreen extends StatelessWidget {
  const GameScreen({
    required this.game,
    this.elapsed = Duration.zero,
    this.clock,
    super.key,
  });

  final Game game;

  /// Time already played, for a restored game.
  final Duration elapsed;

  /// Time source for the timer; tests replace it.
  final Clock? clock;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GameController(game, clock: clock, elapsed: elapsed),
      child: const _GameView(),
    );
  }
}

class _GameView extends StatefulWidget {
  const _GameView();

  @override
  State<_GameView> createState() => _GameViewState();
}

class _GameViewState extends State<_GameView> {
  static const double _maxControlsWidth = 600;

  late final GameController _controller = context.read<GameController>();
  late final SavedGameStore _savedGames = context.read<SavedGameStore>();
  late final StatsStore _stats = context.read<StatsStore>();
  late final AdService _ads = context.read<AdService>();
  late final AppLifecycleListener _lifecycle;
  bool _victoryShown = false;
  int? _savedRevision;
  int? _hintsLeft;

  @override
  void initState() {
    super.initState();
    // Saving right away replaces any older unfinished game. It waits for the
    // first frame because the store notifies listeners such as the home
    // screen, which must not happen during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _save();
    });
    _prepareVideoIfNeeded();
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
      _save();
    }
  }

  /// Saves the game unless it is finished.
  void _save() {
    if (_controller.isWon) return;
    _savedRevision = _controller.game.revision;
    _savedGames.save(_controller.game, _controller.elapsed).ignore();
  }

  /// Loads a video for the next hint as soon as the hints run out, so it is
  /// ready when the player asks.
  void _prepareVideoIfNeeded() {
    final hintsLeft = _controller.game.hintsLeft;
    if (hintsLeft == _hintsLeft) return;
    _hintsLeft = hintsLeft;
    if (_controller.needsVideoForHint) _ads.preloadRewarded();
  }

  void _onGameChanged() {
    if (!_controller.isWon) {
      _prepareVideoIfNeeded();
      // Selection changes notify too; save only when the game changed.
      if (_controller.game.revision != _savedRevision) _save();
      return;
    }
    if (_victoryShown) return;
    _victoryShown = true;
    _savedGames.clear().ignore();
    _stats
        .recordWin(_controller.game.puzzle.difficulty, _controller.elapsed)
        .ignore();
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
    // Keep the time played when leaving the screen.
    _save();
    _controller.removeListener(_onGameChanged);
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final showErrors = context.select<SettingsController, bool>(
      (settings) => settings.showErrors,
    );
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
            // The ad goes at the top, so that thumbs reaching for the digits
            // never hit it.
            Expanded(
              child: BannerAboveBoard(board: Board(showErrors: showErrors)),
            ),
            // On tablets the controls stay within thumb reach of each other
            // instead of stretching across the screen.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxControlsWidth),
              child: const Column(
                children: [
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
          ],
        ),
      ),
    );
  }
}
