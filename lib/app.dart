import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/home/home_screen.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/theme/app_theme.dart';

class SudokuApp extends StatelessWidget {
  const SudokuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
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
