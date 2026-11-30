// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get appTitle => 'Судоку';

  @override
  String get newGame => 'Нова гра';

  @override
  String get chooseDifficulty => 'Оберіть складність';

  @override
  String get difficultyEasy => 'Легкий';

  @override
  String get difficultyMedium => 'Середній';

  @override
  String get difficultyHard => 'Складний';

  @override
  String get difficultyExpert => 'Експерт';

  @override
  String get statistics => 'Статистика';

  @override
  String get settings => 'Налаштування';

  @override
  String get undo => 'Скасувати';

  @override
  String get erase => 'Стерти';

  @override
  String get notes => 'Нотатки';

  @override
  String get hint => 'Підказка';

  @override
  String get solvedTitle => 'Розв\'язано!';

  @override
  String solvedTime(String time) {
    return 'Час: $time';
  }

  @override
  String get continueGame => 'Продовжити';

  @override
  String get replaceGameTitle => 'Почати нову гру?';

  @override
  String get replaceGameMessage => 'Незавершену гру буде втрачено.';

  @override
  String get cancel => 'Скасувати';

  @override
  String get statsStarted => 'Розпочато';

  @override
  String get statsCompleted => 'Завершено';

  @override
  String get statsBestTime => 'Найкращий час';

  @override
  String get statsAverageTime => 'Середній час';

  @override
  String get settingsTheme => 'Тема';

  @override
  String get settingsThemeLight => 'Світла';

  @override
  String get settingsThemeDark => 'Темна';

  @override
  String get settingsFollowSystem => 'Як у системі';

  @override
  String get settingsLanguage => 'Мова';

  @override
  String get settingsShowErrors => 'Показувати помилки';

  @override
  String get settingsShowErrorsDescription =>
      'Неправильні цифри позначаються червоним';

  @override
  String cellPosition(int row, int column) {
    return 'Рядок $row, стовпець $column';
  }

  @override
  String get cellEmpty => 'порожня';

  @override
  String cellNotes(String digits) {
    return 'нотатки $digits';
  }

  @override
  String get cellGiven => 'початкова';

  @override
  String get cellHinted => 'відкрита підказкою';

  @override
  String get cellMistake => 'помилка';

  @override
  String digitCompleted(int digit) {
    return '$digit, усі розставлено';
  }

  @override
  String hintsLeft(int count) {
    return 'Залишилося підказок: $count';
  }

  @override
  String playTime(String time) {
    return 'Час: $time';
  }

  @override
  String get statsNoValue => 'немає';

  @override
  String get settingsPrivacyOptions => 'Параметри конфіденційності';

  @override
  String get settingsPrivacyOptionsDescription =>
      'Як реклама може використовувати ваші дані';

  @override
  String get hintForVideo => 'Підказка за перегляд відео';

  @override
  String get videoHintTitle => 'Підказка за відео?';

  @override
  String get videoHintMessage =>
      'Безкоштовні підказки в цій грі закінчилися. Перегляньте коротке відео, щоб отримати ще одну.';

  @override
  String get videoHintWatch => 'Переглянути';

  @override
  String get videoHintLoading => 'Відео завантажується';

  @override
  String get videoHintUnavailable =>
      'Відео недоступне. Перевірте з\'єднання з інтернетом і спробуйте пізніше.';

  @override
  String get videoHintNotEarned =>
      'Щоб отримати підказку, додивіться відео до кінця.';
}
