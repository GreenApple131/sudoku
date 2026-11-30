import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/l10n/app_localizations.dart';

/// Formats a play time as `m:ss`, or `h:mm:ss` from one hour on.
String formatPlayTime(Duration duration) {
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = twoDigits(duration.inSeconds.remainder(60));
  return hours > 0
      ? '$hours:${twoDigits(minutes)}:$seconds'
      : '$minutes:$seconds';
}

/// Shows the game's play time, refreshed every second.
///
/// Rebuilds only itself, so the board is not redrawn by the timer.
class GameTimer extends StatefulWidget {
  const GameTimer({super.key});

  @override
  State<GameTimer> createState() => _GameTimerState();
}

class _GameTimerState extends State<GameTimer> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (context.read<GameController>().isTimerRunning) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild once more when the game is won, to show the final time.
    context.select<GameController, bool>((controller) => controller.isWon);
    final time = formatPlayTime(context.read<GameController>().elapsed);
    // Its own layer, so the tick every second repaints only the time.
    return RepaintBoundary(
      child: Text(
        time,
        semanticsLabel: AppLocalizations.of(context).playTime(time),
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );
  }
}
