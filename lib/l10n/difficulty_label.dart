import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/l10n/app_localizations.dart';

/// Localized display names for [Difficulty].
extension DifficultyLabel on Difficulty {
  String label(AppLocalizations l10n) => switch (this) {
    Difficulty.easy => l10n.difficultyEasy,
    Difficulty.medium => l10n.difficultyMedium,
    Difficulty.hard => l10n.difficultyHard,
    Difficulty.expert => l10n.difficultyExpert,
  };
}
