import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/theme/app_theme.dart';

/// WCAG contrast ratio between two opaque colors.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  final themes = {'light': AppTheme.light(), 'dark': AppTheme.dark()};

  for (final MapEntry(key: name, value: theme) in themes.entries) {
    group('$name theme', () {
      final scheme = theme.colorScheme;

      test('text on surface meets WCAG AA (4.5:1)', () {
        expect(
          contrastRatio(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('text on primary meets WCAG AA (4.5:1)', () {
        expect(
          contrastRatio(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5),
        );
      });

      // Completed digits on the number pad: no fill, so they sit on surface.
      test('secondary text on surface meets WCAG AA (4.5:1)', () {
        expect(
          contrastRatio(scheme.onSurfaceVariant, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('primary is distinguishable from surface (3:1)', () {
        expect(
          contrastRatio(scheme.primary, scheme.surface),
          greaterThanOrEqualTo(3),
        );
      });
    });
  }

  test('themes have the expected brightness', () {
    expect(AppTheme.light().brightness, Brightness.light);
    expect(AppTheme.dark().brightness, Brightness.dark);
  });
}
