import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/services/ads/ad_service.dart';

/// Offers a rewarded video for one more hint. Once the reward is earned the
/// hint is credited and revealed right away.
///
/// Nothing is credited when the player cancels, closes the video early or
/// no video can be shown; the last two are explained.
Future<void> offerVideoHint(BuildContext context) async {
  final controller = context.read<GameController>();
  final ads = context.read<AdService>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final outcome = await showDialog<RewardOutcome>(
    context: context,
    builder: (_) => VideoHintDialog(ads: ads),
  );
  if (!context.mounted) return;
  switch (outcome) {
    case RewardOutcome.earned:
      controller.earnHint();
    case RewardOutcome.closedEarly:
      messenger.showSnackBar(SnackBar(content: Text(l10n.videoHintNotEarned)));
    case RewardOutcome.unavailable:
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.videoHintUnavailable)),
      );
    case null:
      // Cancelled.
      break;
  }
  // Gets the next video ready in case the player wants another hint.
  if (controller.needsVideoForHint) ads.preloadRewarded();
}

/// Asks before showing the video; it plays only after the player agrees.
///
/// Closes with how the video ended, or `null` when cancelled.
class VideoHintDialog extends StatefulWidget {
  const VideoHintDialog({required this.ads, super.key});

  final AdService ads;

  @override
  State<VideoHintDialog> createState() => _VideoHintDialogState();
}

class _VideoHintDialogState extends State<VideoHintDialog> {
  bool _loading = false;

  /// Set as soon as the dialog starts closing, however it is closed. It
  /// stays mounted while it animates out, so `mounted` is not enough.
  bool _closed = false;

  Future<void> _watch() async {
    setState(() => _loading = true);
    final navigator = Navigator.of(context);
    final ready = await widget.ads.prepareRewarded();
    // Cancelled while the video was loading: it must not appear any more.
    if (_closed) return;
    final outcome = ready
        ? await widget.ads.showRewarded()
        : RewardOutcome.unavailable;
    if (!_closed) navigator.pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope<RewardOutcome>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _closed = true;
      },
      child: AlertDialog(
        title: Text(l10n.videoHintTitle),
        content: Text(l10n.videoHintMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('watch-video'),
            onPressed: _loading ? null : _watch,
            child: _loading
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: l10n.videoHintLoading,
                    ),
                  )
                : Text(l10n.videoHintWatch),
          ),
        ],
      ),
    );
  }
}
