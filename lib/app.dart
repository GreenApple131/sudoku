import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/game/puzzle_cache.dart';
import 'package:sudoku/features/game/saved_game_store.dart';
import 'package:sudoku/features/home/home_screen.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/services/ads/ad_service.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/theme/app_theme.dart';

class SudokuApp extends StatelessWidget {
  const SudokuApp({
    required this.store,
    required this.ads,
    this.generate = generateInBackground,
    super.key,
  });

  final KeyValueStore store;

  /// Ads; tests replace the ad SDK.
  final AdService ads;

  /// How new puzzles are made; tests replace the background isolate.
  final GeneratePuzzle generate;

  @override
  Widget build(BuildContext context) {
    return AppProviders(
      store: store,
      ads: ads,
      generate: generate,
      child: const _App(),
    );
  }
}

class _App extends StatefulWidget {
  const _App();

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  @override
  void initState() {
    super.initState();
    // Prepares a puzzle of every level and asks for ad consent once the
    // first frame is shown, so neither delays the start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PuzzleCache>().fill().ignore();
      context.read<AdService>().start().ignore();
    });
  }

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
  const AppProviders({
    required this.store,
    required this.ads,
    required this.child,
    this.generate = generateInBackground,
    super.key,
  });

  final KeyValueStore store;
  final AdService ads;
  final Widget child;

  /// How the [PuzzleCache] makes new puzzles.
  final GeneratePuzzle generate;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (_) => PuzzleCache(generate: generate)),
        // Created by the caller, which outlives the app.
        ChangeNotifierProvider<AdService>.value(value: ads),
        ChangeNotifierProvider(create: (_) => SavedGameStore(store)),
        ChangeNotifierProvider(create: (_) => StatsStore(store)),
        ChangeNotifierProvider(create: (_) => SettingsController(store)),
      ],
      child: child,
    );
  }
}
