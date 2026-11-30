// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Sudoku';

  @override
  String get newGame => 'New game';

  @override
  String get chooseDifficulty => 'Choose difficulty';

  @override
  String get difficultyEasy => 'Easy';

  @override
  String get difficultyMedium => 'Medium';

  @override
  String get difficultyHard => 'Hard';

  @override
  String get difficultyExpert => 'Expert';

  @override
  String get statistics => 'Statistics';

  @override
  String get settings => 'Settings';

  @override
  String get undo => 'Undo';

  @override
  String get erase => 'Erase';

  @override
  String get notes => 'Notes';

  @override
  String get hint => 'Hint';

  @override
  String get solvedTitle => 'Solved!';

  @override
  String solvedTime(String time) {
    return 'Time: $time';
  }

  @override
  String get continueGame => 'Continue';

  @override
  String get replaceGameTitle => 'Start a new game?';

  @override
  String get replaceGameMessage => 'Your unfinished game will be lost.';

  @override
  String get cancel => 'Cancel';

  @override
  String get statsStarted => 'Started';

  @override
  String get statsCompleted => 'Completed';

  @override
  String get statsBestTime => 'Best time';

  @override
  String get statsAverageTime => 'Average time';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsFollowSystem => 'Same as system';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsShowErrors => 'Show mistakes';

  @override
  String get settingsShowErrorsDescription => 'Wrong digits are marked in red';

  @override
  String cellPosition(int row, int column) {
    return 'Row $row, column $column';
  }

  @override
  String get cellEmpty => 'empty';

  @override
  String cellNotes(String digits) {
    return 'notes $digits';
  }

  @override
  String get cellGiven => 'given';

  @override
  String get cellHinted => 'revealed by a hint';

  @override
  String get cellMistake => 'mistake';

  @override
  String digitCompleted(int digit) {
    return '$digit, all placed';
  }

  @override
  String hintsLeft(int count) {
    return 'Hints left: $count';
  }

  @override
  String playTime(String time) {
    return 'Time: $time';
  }

  @override
  String get statsNoValue => 'none';

  @override
  String get settingsPrivacyOptions => 'Privacy options';

  @override
  String get settingsPrivacyOptionsDescription => 'How ads may use your data';

  @override
  String get hintForVideo => 'Watch a video for a hint';

  @override
  String get videoHintTitle => 'Get a hint for a video?';

  @override
  String get videoHintMessage =>
      'The free hints for this game are used up. Watch a short video to get one more.';

  @override
  String get videoHintWatch => 'Watch';

  @override
  String get videoHintLoading => 'Loading the video';

  @override
  String get videoHintUnavailable =>
      'The video is unavailable. Check your internet connection and try again later.';

  @override
  String get videoHintNotEarned => 'Watch the video to the end to get a hint.';
}
