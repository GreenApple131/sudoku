import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:sudoku/services/json_fields.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/services/storage_keys.dart';

/// Interface language: the system's, or a fixed one.
enum AppLanguage {
  system(null),
  uk(Locale('uk')),
  en(Locale('en'));

  const AppLanguage(this.locale);

  /// The locale to force, or `null` to follow the system.
  final Locale? locale;
}

/// User preferences, persisted as JSON. Unreadable data falls back to the
/// defaults instead of crashing.
class SettingsController extends ChangeNotifier {
  SettingsController(this._store) {
    _load();
  }

  final KeyValueStore _store;

  static const int _version = 1;

  ThemeMode _themeMode = ThemeMode.system;
  AppLanguage _language = AppLanguage.system;
  bool _showErrors = true;

  ThemeMode get themeMode => _themeMode;
  AppLanguage get language => _language;
  bool get showErrors => _showErrors;

  Future<void> setThemeMode(ThemeMode value) {
    _themeMode = value;
    return _changed();
  }

  Future<void> setLanguage(AppLanguage value) {
    _language = value;
    return _changed();
  }

  Future<void> setShowErrors(bool value) {
    _showErrors = value;
    return _changed();
  }

  Future<void> _changed() {
    notifyListeners();
    return _store.write(
      StorageKeys.settings,
      jsonEncode({
        'version': _version,
        'theme': _themeMode.name,
        'language': _language.name,
        'showErrors': _showErrors,
      }),
    );
  }

  void _load() {
    final raw = _store.read(StorageKeys.settings);
    if (raw == null) return;
    try {
      final map = asJsonObject(jsonDecode(raw));
      if (map.intField('version') != _version) {
        throw const FormatException('Unsupported settings version');
      }
      final themeMode = map.enumField('theme', ThemeMode.values);
      final language = map.enumField('language', AppLanguage.values);
      final showErrors = map.boolField('showErrors');
      _themeMode = themeMode;
      _language = language;
      _showErrors = showErrors;
    } on Object catch (error) {
      if (error is! FormatException && error is! TypeError) rethrow;
      unawaited(_store.delete(StorageKeys.settings));
    }
  }
}
