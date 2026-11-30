import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/features/game/widgets/game_timer.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/l10n/difficulty_label.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stats = context.watch<StatsStore>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.statistics)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final difficulty in Difficulty.values)
              _LevelCard(
                key: ValueKey('stats-${difficulty.name}'),
                title: difficulty.label(l10n),
                stats: stats.of(difficulty),
              ),
          ],
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.title, required this.stats, super.key});

  final String title;
  final LevelStats stats;

  static const String _none = '—';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    String time(Duration? value) =>
        value == null ? _none : formatPlayTime(value);

    // Each row is read as one phrase, such as "Best time, 9:12".
    Widget row(String label, String value) => MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: textTheme.bodyLarge)),
            Text(
              value,
              semanticsLabel: value == _none ? l10n.statsNoValue : null,
              style: textTheme.bodyLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: textTheme.titleMedium),
            ),
            const SizedBox(height: 8),
            row(l10n.statsStarted, '${stats.started}'),
            row(l10n.statsCompleted, '${stats.completed}'),
            row(l10n.statsBestTime, time(stats.best)),
            row(l10n.statsAverageTime, time(stats.average)),
          ],
        ),
      ),
    );
  }
}
