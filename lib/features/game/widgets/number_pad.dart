import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/theme/app_theme.dart';

/// Buttons for digits 1–9.
///
/// Uses one row when nine buttons of at least [AppTheme.minTapTarget] fit,
/// otherwise two rows (1–5 and 6–9).
class NumberPad extends StatelessWidget {
  const NumberPad({super.key});

  static const double buttonHeight = 56;
  static const double _gap = 4;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<GameController>();
    final game = controller.game;

    Widget button(int digit, double width) => SizedBox(
      width: width,
      height: buttonHeight,
      child: DigitButton(
        key: ValueKey('digit-$digit'),
        digit: digit,
        completed: game.isDigitComplete(digit),
        onPressed: () => controller.enterDigit(digit),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final oneRowWidth = (constraints.maxWidth - 8 * _gap) / 9;
        if (oneRowWidth >= AppTheme.minTapTarget) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (var d = 1; d <= 9; d++) button(d, oneRowWidth)],
          );
        }
        final width = (constraints.maxWidth - 4 * _gap) / 5;
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [for (var d = 1; d <= 5; d++) button(d, width)],
            ),
            const SizedBox(height: _gap),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: _gap,
              children: [for (var d = 6; d <= 9; d++) button(d, width)],
            ),
          ],
        );
      },
    );
  }
}

/// A digit button; a [completed] digit is dimmed and gets a check mark.
class DigitButton extends StatelessWidget {
  const DigitButton({
    required this.digit,
    required this.completed,
    required this.onPressed,
    super.key,
  });

  final int digit;
  final bool completed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final faded = scheme.onSurface.withValues(alpha: 0.45);
    return FilledButton.tonal(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: Size.zero,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: completed
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$digit',
                  style: TextStyle(fontSize: 22, height: 1, color: faded),
                ),
                Icon(Icons.check, size: 16, color: faded),
              ],
            )
          : Text('$digit', style: const TextStyle(fontSize: 26, height: 1)),
    );
  }
}
