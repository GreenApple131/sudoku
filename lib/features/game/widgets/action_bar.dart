import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/features/game/video_hint.dart';
import 'package:sudoku/l10n/app_localizations.dart';

/// Undo, erase, notes and hint buttons.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key});

  /// A large system font enlarges the labels only up to this factor, keeping
  /// them in proportion with the icons.
  static const double maxTextScale = 1.5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Rebuilds only when a button's state changes.
    context.select<GameController, (bool, bool, bool, bool, int)>(
      (controller) => (
        controller.canUndo,
        controller.canErase,
        controller.isWon,
        controller.notesMode,
        controller.game.hintsLeft,
      ),
    );
    final controller = context.read<GameController>();
    final hintsLeft = controller.game.hintsLeft;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxTextScale,
      child: Row(
        children: [
          Expanded(
            child: ActionButton(
              key: const ValueKey('action-undo'),
              icon: Icons.undo,
              label: l10n.undo,
              onPressed: controller.canUndo ? controller.undo : null,
            ),
          ),
          Expanded(
            child: ActionButton(
              key: const ValueKey('action-erase'),
              icon: Icons.backspace_outlined,
              label: l10n.erase,
              onPressed: controller.canErase ? controller.erase : null,
            ),
          ),
          Expanded(
            child: ActionButton(
              key: const ValueKey('action-notes'),
              // Filled vs outlined icon: the state is not shown by color alone.
              icon: controller.notesMode ? Icons.edit : Icons.edit_outlined,
              label: l10n.notes,
              selected: controller.notesMode,
              onPressed: controller.toggleNotesMode,
            ),
          ),
          Expanded(
            child: ActionButton(
              key: const ValueKey('action-hint'),
              icon: Icons.lightbulb_outline,
              label: l10n.hint,
              // Once the hints are used up, a play sign: the next one comes
              // with a video.
              badge: hintsLeft > 0
                  ? Text('$hintsLeft')
                  : const Icon(Icons.play_arrow),
              badgeDescription: hintsLeft > 0
                  ? l10n.hintsLeft(hintsLeft)
                  : l10n.hintForVideo,
              onPressed: controller.isWon
                  ? null
                  : controller.canHint
                  ? controller.hint
                  : () => offerVideoHint(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// An icon with a label underneath.
class ActionButton extends StatelessWidget {
  const ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected,
    this.badge,
    this.badgeDescription,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// For a toggle, whether it is on, which fills its background and is
  /// announced by screen readers; `null` for a plain button.
  final bool? selected;

  /// A count or a small icon shown on the icon.
  final Widget? badge;

  /// What screen readers say instead of [badge], after the label.
  final String? badgeDescription;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isOn = selected ?? false;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 56),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: isOn ? scheme.primaryContainer : null,
        foregroundColor: isOn ? scheme.onPrimaryContainer : null,
      ),
      child: Semantics(
        toggled: selected,
        value: badgeDescription,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badge case final badge?)
              // Accent instead of the default error color: a count, not a
              // problem.
              Badge(
                // Part of the icon, which keeps its size with a large font;
                // scaled, the count would cover the icon. Screen readers get
                // it from [badgeDescription].
                label: ExcludeSemantics(
                  child: MediaQuery.withNoTextScaling(
                    child: IconTheme.merge(
                      data: IconThemeData(color: scheme.onPrimary, size: 12),
                      child: badge,
                    ),
                  ),
                ),
                backgroundColor: scheme.primary,
                textColor: scheme.onPrimary,
                // A digit or the play sign fits in a 16 dp circle.
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Icon(icon),
              )
            else
              Icon(icon),
            const SizedBox(height: 4),
            // A label too long for the button shrinks instead of being cut.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
