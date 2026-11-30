import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sudoku/services/ads/ad_service.dart';

/// The tallest large anchored banner Google documents for a screen
/// [height] dp tall: 20 % of it, between 50 and 150 dp.
double tallestBanner(double height) => (height * 0.2).clamp(50, 150);

/// Stands in for the ad SDK: records what the app asks for and answers as
/// configured.
class FakeAdService extends AdService {
  FakeAdService({
    this.largeBannerHeightOverride,
    this.videoReady = true,
    this.outcome = RewardOutcome.earned,
    this._privacyOptionsRequired = false,
  });

  static const Key bannerKey = ValueKey('fake-banner');

  /// The large banner's height; by default the tallest for the test screen.
  double? largeBannerHeightOverride;

  /// Whether the last banner shown was the large one.
  bool? lastBannerLarge;

  /// Whether a banner ad has arrived; without one the banner is empty.
  bool get bannerLoaded => _bannerLoaded;
  bool _bannerLoaded = true;
  set bannerLoaded(bool value) {
    _bannerLoaded = value;
    notifyListeners();
  }

  /// Whether [prepareRewarded] finds a video.
  bool videoReady;

  /// How [showRewarded] ends.
  RewardOutcome outcome;

  /// When set, [start] waits for it, like a slow consent request.
  Completer<void>? startGate;

  /// Called when [start] is, to see what the app had done by then.
  void Function()? onStart;

  /// When set, [prepareRewarded] waits for it, like a slow network.
  Completer<void>? videoGate;

  int starts = 0;
  int privacyOptionsShown = 0;
  int preloads = 0;
  int prepares = 0;
  int shows = 0;

  bool _privacyOptionsRequired;

  @override
  bool get privacyOptionsRequired => _privacyOptionsRequired;

  set privacyOptionsRequired(bool value) {
    _privacyOptionsRequired = value;
    notifyListeners();
  }

  @override
  Future<void> start() async {
    starts++;
    onStart?.call();
    await startGate?.future;
  }

  @override
  Future<void> showPrivacyOptions() async => privacyOptionsShown++;

  @override
  double? largeBannerHeight(double width) {
    if (largeBannerHeightOverride case final height?) return height;
    final view = WidgetsBinding.instance.platformDispatcher.implicitView!;
    return tallestBanner(view.physicalSize.height / view.devicePixelRatio);
  }

  @override
  Widget banner(double width, {required bool large}) {
    lastBannerLarge = large;
    if (!_bannerLoaded) return const SizedBox.shrink();
    return const ColoredBox(
      key: bannerKey,
      color: Color(0xFFBDBDBD),
      child: SizedBox.expand(),
    );
  }

  @override
  void preloadRewarded() => preloads++;

  @override
  Future<bool> prepareRewarded() async {
    prepares++;
    await videoGate?.future;
    return videoReady;
  }

  @override
  Future<RewardOutcome> showRewarded() async {
    shows++;
    return videoReady ? outcome : RewardOutcome.unavailable;
  }
}
