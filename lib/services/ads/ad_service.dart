import 'package:flutter/widgets.dart';

/// How an offer of a rewarded video ended.
enum RewardOutcome {
  /// The video was watched long enough to earn the reward.
  earned,

  /// The player closed the video before earning the reward.
  closedEarly,

  /// No video could be shown: no network, no ad to fill the request, an
  /// error, or ads may not be requested.
  unavailable,
}

/// All advertising behind one interface, so that the game runs and is tested
/// without the ad SDK.
///
/// Notifies listeners when ads become possible, a banner size becomes known
/// or the privacy options requirement changes.
abstract class AdService extends ChangeNotifier {
  /// Asks for consent if required and starts the ad SDK once ads may be
  /// requested.
  ///
  /// Called once per launch, after the first frame; nothing waits for it.
  Future<void> start();

  /// Whether the settings must offer a way to review or change the consent.
  bool get privacyOptionsRequired;

  /// Shows the form where the user reviews or changes their consent.
  Future<void> showPrivacyOptions();

  /// The height of the standard banner, used where the large one would
  /// shrink the board.
  static const double standardBannerHeight = 50;

  /// The height of the large anchored adaptive banner across a screen
  /// [width] dp wide, or `null` while it is unknown or none fits.
  double? largeBannerHeight(double width);

  /// A banner across a screen [width] dp wide: the [large] one,
  /// [largeBannerHeight] tall, or the standard one, [standardBannerHeight]
  /// tall. Empty while no ad is loaded.
  Widget banner(double width, {required bool large});

  /// Starts loading a rewarded video in the background, unless one is ready
  /// or loading, so that it is ready when the player asks for one.
  void preloadRewarded();

  /// Whether a rewarded video can be shown now, waiting for it to load if
  /// needed.
  Future<bool> prepareRewarded();

  /// Shows the video that [prepareRewarded] made ready and completes when
  /// the player closes it.
  Future<RewardOutcome> showRewarded();
}
