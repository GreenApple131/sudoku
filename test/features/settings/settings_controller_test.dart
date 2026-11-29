import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/services/storage_keys.dart';

void main() {
  test('defaults follow the system and show errors', () {
    final settings = SettingsController(MemoryKeyValueStore());
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.language, AppLanguage.system);
    expect(settings.language.locale, isNull);
    expect(settings.showErrors, isTrue);
  });

  test('changes persist across instances', () async {
    final memory = MemoryKeyValueStore();
    final settings = SettingsController(memory);
    await settings.setThemeMode(ThemeMode.dark);
    await settings.setLanguage(AppLanguage.uk);
    await settings.setShowErrors(false);

    final reopened = SettingsController(memory);
    expect(reopened.themeMode, ThemeMode.dark);
    expect(reopened.language, AppLanguage.uk);
    expect(reopened.language.locale, const Locale('uk'));
    expect(reopened.showErrors, isFalse);
  });

  test('notifies listeners on every change', () async {
    final settings = SettingsController(MemoryKeyValueStore());
    var notifications = 0;
    settings.addListener(() => notifications++);
    await settings.setThemeMode(ThemeMode.light);
    await settings.setLanguage(AppLanguage.en);
    await settings.setShowErrors(false);
    expect(notifications, 3);
  });

  group('corrupt data falls back to the defaults', () {
    const cases = {
      'not JSON': 'garbage',
      'a list': '[]',
      'unknown version':
          '{"version":9,"theme":"dark","language":"uk","showErrors":false}',
      'unknown theme':
          '{"version":1,"theme":"pink","language":"uk","showErrors":false}',
      'unknown language':
          '{"version":1,"theme":"dark","language":"fr","showErrors":false}',
      'flag as text':
          '{"version":1,"theme":"dark","language":"uk","showErrors":"no"}',
      'missing field': '{"version":1,"theme":"dark","language":"uk"}',
    };
    for (final MapEntry(key: name, value: raw) in cases.entries) {
      test(name, () {
        final memory = MemoryKeyValueStore({StorageKeys.settings: raw});
        final settings = SettingsController(memory);
        expect(settings.themeMode, ThemeMode.system);
        expect(settings.language, AppLanguage.system);
        expect(settings.showErrors, isTrue);
        expect(memory.values.containsKey(StorageKeys.settings), isFalse);
      });
    }
  });
}
