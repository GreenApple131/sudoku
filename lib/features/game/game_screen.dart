import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/l10n/difficulty_label.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({required this.difficulty, super.key});

  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(difficulty.label(l10n))),
      body: const SizedBox.expand(),
    );
  }
}
