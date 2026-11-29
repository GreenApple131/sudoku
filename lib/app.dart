import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/game/saved_game_store.dart';
import 'package:sudoku/features/home/home_screen.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/theme/app_theme.dart';

class SudokuApp extends StatelessWidget {
  const SudokuApp({required this.store, super.key});

  final KeyValueStore store;

  @override
  Widget build(BuildContext context) {
    return AppProviders(store: store, child: const _App());
  }
}

class _App extends StatelessWidget {
  const _App();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      // Null follows the system language.
      locale: settings.language.locale,
      // Built by hand instead of AppLocalizations.localizationsDelegates,
      // which still points at the deprecated flutter_localizations delegates.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      // English comes first, so it is the fallback for unsupported locales.
      supportedLocales: const [Locale('en'), Locale('uk')],
      home: const HomeScreen(),
    );
  }
}

/// App-wide state shared by all screens, persisted in [store].
class AppProviders extends StatelessWidget {
  const AppProviders({required this.store, required this.child, super.key});

  final KeyValueStore store;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SavedGameStore(store)),
        ChangeNotifierProvider(create: (_) => StatsStore(store)),
        ChangeNotifierProvider(create: (_) => SettingsController(store)),
      ],
      child: child,
    );
  }
}
