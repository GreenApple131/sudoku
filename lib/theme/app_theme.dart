import 'package:material_ui/material_ui.dart';

/// Light and dark themes built around a single accent color.
abstract final class AppTheme {
  /// The only accent color in the app; every other color is derived from it.
  static const Color accent = Color(0xFF2E7D32);

  /// Minimum touch target recommended by the design principles.
  static const double minTapTarget = 48;

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    );
    const buttonSize = Size(64, minTapTarget);
    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: buttonSize),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: buttonSize),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: buttonSize),
      ),
    );
  }
}
