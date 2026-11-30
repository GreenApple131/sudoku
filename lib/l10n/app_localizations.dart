import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_uk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('uk'),
  ];

  /// Application name shown on the home screen and in the task switcher.
  ///
  /// In en, this message translates to:
  /// **'Sudoku'**
  String get appTitle;

  /// Home screen button that starts a new puzzle.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get newGame;

  /// Title of the sheet where the player picks a difficulty level.
  ///
  /// In en, this message translates to:
  /// **'Choose difficulty'**
  String get chooseDifficulty;

  /// Difficulty level name.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get difficultyEasy;

  /// Difficulty level name.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get difficultyMedium;

  /// Difficulty level name.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get difficultyHard;

  /// Difficulty level name.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get difficultyExpert;

  /// Home screen button and title of the statistics screen.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// Home screen button and title of the settings screen.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Game action that reverts the last move.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Game action that clears the selected cell.
  ///
  /// In en, this message translates to:
  /// **'Erase'**
  String get erase;

  /// Game action that toggles entering digits as notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// Game action that reveals the correct digit in a cell.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get hint;

  /// Title of the dialog shown when the puzzle is solved.
  ///
  /// In en, this message translates to:
  /// **'Solved!'**
  String get solvedTitle;

  /// Play time in the victory dialog.
  ///
  /// In en, this message translates to:
  /// **'Time: {time}'**
  String solvedTime(String time);

  /// Home screen button that resumes the unfinished game.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueGame;

  /// Title of the dialog shown before an unfinished game is replaced.
  ///
  /// In en, this message translates to:
  /// **'Start a new game?'**
  String get replaceGameTitle;

  /// Message of the dialog shown before an unfinished game is replaced.
  ///
  /// In en, this message translates to:
  /// **'Your unfinished game will be lost.'**
  String get replaceGameMessage;

  /// Button that closes a dialog without doing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Statistics: number of games started on a level.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get statsStarted;

  /// Statistics: number of games solved on a level.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statsCompleted;

  /// Statistics: shortest solving time on a level.
  ///
  /// In en, this message translates to:
  /// **'Best time'**
  String get statsBestTime;

  /// Statistics: mean solving time on a level.
  ///
  /// In en, this message translates to:
  /// **'Average time'**
  String get statsAverageTime;

  /// Settings section for light or dark appearance.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// Theme option.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// Theme option.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// Theme or language option that follows the device setting.
  ///
  /// In en, this message translates to:
  /// **'Same as system'**
  String get settingsFollowSystem;

  /// Settings section for the interface language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// Setting that marks wrong digits on the board.
  ///
  /// In en, this message translates to:
  /// **'Show mistakes'**
  String get settingsShowErrors;

  /// Explanation under the show mistakes setting.
  ///
  /// In en, this message translates to:
  /// **'Wrong digits are marked in red'**
  String get settingsShowErrorsDescription;

  /// Screen reader label of a board cell.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {column}'**
  String cellPosition(int row, int column);

  /// Screen reader: a board cell without a digit or notes.
  ///
  /// In en, this message translates to:
  /// **'empty'**
  String get cellEmpty;

  /// Screen reader: notes written in a board cell.
  ///
  /// In en, this message translates to:
  /// **'notes {digits}'**
  String cellNotes(String digits);

  /// Screen reader: the digit was filled at the start and cannot be changed.
  ///
  /// In en, this message translates to:
  /// **'given'**
  String get cellGiven;

  /// Screen reader: the digit was revealed by a hint and cannot be changed.
  ///
  /// In en, this message translates to:
  /// **'revealed by a hint'**
  String get cellHinted;

  /// Screen reader: the digit differs from the solution.
  ///
  /// In en, this message translates to:
  /// **'mistake'**
  String get cellMistake;

  /// Screen reader label of a number pad digit that is already on the board nine times.
  ///
  /// In en, this message translates to:
  /// **'{digit}, all placed'**
  String digitCompleted(int digit);

  /// Screen reader: number of free hints left in this game.
  ///
  /// In en, this message translates to:
  /// **'Hints left: {count}'**
  String hintsLeft(int count);

  /// Screen reader label of the game timer.
  ///
  /// In en, this message translates to:
  /// **'Time: {time}'**
  String playTime(String time);

  /// Screen reader: a statistic with no value yet, shown as a dash.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get statsNoValue;

  /// Settings item that opens Google's form for changing consent to personalised ads; shown only where the law requires it.
  ///
  /// In en, this message translates to:
  /// **'Privacy options'**
  String get settingsPrivacyOptions;

  /// Explanation under the privacy options item.
  ///
  /// In en, this message translates to:
  /// **'How ads may use your data'**
  String get settingsPrivacyOptionsDescription;

  /// Screen reader: on the hint button once the free hints are used up.
  ///
  /// In en, this message translates to:
  /// **'Watch a video for a hint'**
  String get hintForVideo;

  /// Title of the dialog that offers a rewarded video for one more hint.
  ///
  /// In en, this message translates to:
  /// **'Get a hint for a video?'**
  String get videoHintTitle;

  /// Text of the dialog that offers a rewarded video for one more hint.
  ///
  /// In en, this message translates to:
  /// **'The free hints for this game are used up. Watch a short video to get one more.'**
  String get videoHintMessage;

  /// Button that starts the rewarded video.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get videoHintWatch;

  /// Screen reader: the progress indicator while the video loads.
  ///
  /// In en, this message translates to:
  /// **'Loading the video'**
  String get videoHintLoading;

  /// Message when no rewarded video can be shown, for example offline.
  ///
  /// In en, this message translates to:
  /// **'The video is unavailable. Check your internet connection and try again later.'**
  String get videoHintUnavailable;

  /// Message when the video was closed before the reward.
  ///
  /// In en, this message translates to:
  /// **'Watch the video to the end to get a hint.'**
  String get videoHintNotEarned;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'uk'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'uk':
      return AppLocalizationsUk();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
