import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:sudoku/services/ads/ad_service.dart';
import 'package:sudoku/services/ads/ad_unit_ids.dart';

/// Ads from Google AdMob, with consent gathered by Google's User Messaging
/// Platform (UMP).
class GoogleAdService extends AdService {
  /// A hashed device ID that the UMP SDK logs on its first request. Building
  /// with `--dart-define=CONSENT_TEST_DEVICE=<id>` shows the consent form on
  /// that device as if it were in the EEA. Ignored in release builds.
  static const String _consentTestDevice = String.fromEnvironment(
    'CONSENT_TEST_DEVICE',
  );

  /// A loaded video older than this is replaced, as it may have expired.
  static const Duration _rewardedLifetime = Duration(hours: 1);

  /// How long the player waits for a video before hearing it is unavailable.
  static const Duration _rewardedWait = Duration(seconds: 10);

  bool _started = false;
  bool _privacyOptionsRequired = false;

  /// Starting the SDK; `null` until consent allows ads.
  Future<void>? _initialization;
  bool _canLoadAds = false;

  /// Banner sizes by screen width; `null` when no banner fits.
  final Map<int, AdSize?> _bannerSizes = {};
  final Set<int> _measuring = {};

  RewardedAd? _rewarded;
  final Stopwatch _rewardedAge = Stopwatch();
  Future<bool>? _rewardedLoading;
  bool _rewardedWanted = false;

  @override
  bool get privacyOptionsRequired => _privacyOptionsRequired;

  @override
  Future<void> start() async {
    if (_started) return;
    _started = true;
    // The banner size takes a platform call; knowing it before a game opens
    // keeps the game screen from shifting.
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    if (view != null) {
      bannerHeight(view.physicalSize.width / view.devicePixelRatio);
    }
    try {
      // Consent is updated on every launch; when the update fails, offline
      // for example, consent from an earlier launch still applies.
      if (await _requestConsentInfoUpdate()) {
        // Consent from an earlier launch lets ads start before the form.
        await _initializeIfAllowed();
        await ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) debugPrint('Consent form: ${error.message}');
        });
      }
      await _initializeIfAllowed();
      await _updatePrivacyOptionsRequired();
    } on Object catch (error) {
      debugPrint('Ads: $error');
    }
  }

  /// Completes with whether the consent information was updated.
  Future<bool> _requestConsentInfoUpdate() {
    final done = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(consentDebugSettings: _consentDebugSettings()),
      () => done.complete(true),
      (error) {
        debugPrint('Consent update: ${error.message}');
        done.complete(false);
      },
    );
    return done.future;
  }

  ConsentDebugSettings? _consentDebugSettings() {
    if (kReleaseMode || _consentTestDevice.isEmpty) return null;
    return ConsentDebugSettings(
      debugGeography: DebugGeography.debugGeographyEea,
      testIdentifiers: [_consentTestDevice],
    );
  }

  /// Starts the SDK once, as soon as consent allows requesting ads.
  Future<void> _initializeIfAllowed() async {
    if (_initialization == null &&
        await ConsentInformation.instance.canRequestAds()) {
      _initialization ??= _initialize();
    }
    await _initialization;
  }

  Future<void> _initialize() async {
    await MobileAds.instance.initialize();
    _canLoadAds = true;
    notifyListeners();
    if (_rewardedWanted) _loadRewarded().ignore();
  }

  Future<void> _updatePrivacyOptionsRequired() async {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    final required = status == PrivacyOptionsRequirementStatus.required;
    if (required == _privacyOptionsRequired) return;
    _privacyOptionsRequired = required;
    notifyListeners();
  }

  @override
  Future<void> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Privacy options: ${error.message}');
      });
      await _initializeIfAllowed();
      await _updatePrivacyOptionsRequired();
    } on Object catch (error) {
      debugPrint('Privacy options: $error');
    }
  }

  @override
  double? bannerHeight(double width) {
    final key = width.truncate();
    if (!_bannerSizes.containsKey(key)) {
      _measureBanner(key).ignore();
      return null;
    }
    return _bannerSizes[key]?.height.toDouble();
  }

  Future<void> _measureBanner(int width) async {
    if (!_measuring.add(width)) return;
    AdSize? size;
    try {
      size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    } on Object catch (error) {
      debugPrint('Banner size: $error');
    }
    _bannerSizes[width] = size;
    notifyListeners();
  }

  @override
  Widget banner(double width) {
    final key = width.truncate();
    return _Banner(key: ValueKey(key), ads: this, width: key);
  }

  @override
  void preloadRewarded() {
    _rewardedWanted = true;
    if (_canLoadAds) _loadRewarded().ignore();
  }

  @override
  Future<bool> prepareRewarded() async {
    _rewardedWanted = true;
    final initialization = _initialization;
    if (initialization == null) return false;
    try {
      return await initialization
          .then((_) => _loadRewarded())
          .timeout(_rewardedWait);
    } on Object {
      // Too slow, or the SDK failed to start.
      return false;
    }
  }

  /// Loads a video unless a fresh one is ready or loading; completes with
  /// whether one is ready.
  Future<bool> _loadRewarded() {
    if (_rewarded != null && _rewardedAge.elapsed < _rewardedLifetime) {
      return Future.value(true);
    }
    _discardRewarded();
    return _rewardedLoading ??= _requestRewarded().whenComplete(() {
      _rewardedLoading = null;
    });
  }

  Future<bool> _requestRewarded() async {
    final loaded = Completer<bool>();
    try {
      await RewardedAd.load(
        adUnitId: AdUnitIds.rewarded,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewarded = ad;
            _rewardedAge
              ..reset()
              ..start();
            loaded.complete(true);
          },
          onAdFailedToLoad: (error) {
            debugPrint('Rewarded video: ${error.message}');
            loaded.complete(false);
          },
        ),
      );
    } on Object catch (error) {
      debugPrint('Rewarded video: $error');
      return false;
    }
    return loaded.future;
  }

  void _discardRewarded() {
    _rewarded?.dispose().ignore();
    _rewarded = null;
  }

  @override
  Future<RewardOutcome> showRewarded() async {
    final ad = _rewarded;
    if (ad == null || _rewardedAge.elapsed >= _rewardedLifetime) {
      _discardRewarded();
      return RewardOutcome.unavailable;
    }
    // A video is shown only once.
    _rewarded = null;
    final closed = Completer<RewardOutcome>();
    void close(RewardOutcome outcome) {
      ad.dispose().ignore();
      if (!closed.isCompleted) closed.complete(outcome);
    }

    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) =>
          close(earned ? RewardOutcome.earned : RewardOutcome.closedEarly),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('Rewarded video: ${error.message}');
        close(RewardOutcome.unavailable);
      },
    );
    try {
      await ad.show(onUserEarnedReward: (_, _) => earned = true);
    } on Object catch (error) {
      debugPrint('Rewarded video: $error');
      close(RewardOutcome.unavailable);
    }
    return closed.future;
  }
}

/// An anchored adaptive banner, requested once ads are allowed and its size
/// is known.
class _Banner extends StatefulWidget {
  const _Banner({required this.ads, required this.width, super.key});

  final GoogleAdService ads;
  final int width;

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    widget.ads.addListener(_load);
    _load();
  }

  void _load() {
    final size = widget.ads._bannerSizes[widget.width];
    if (!widget.ads._canLoadAds || size == null) return;
    // One request per screen: a failure leaves the place empty, and the ad
    // unit refreshes a loaded banner on its own.
    widget.ads.removeListener(_load);
    _ad = BannerAd(
      adUnitId: AdUnitIds.banner,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner: ${error.message}');
          ad.dispose().ignore();
          _ad = null;
        },
      ),
    );
    _ad?.load().ignore();
  }

  @override
  void dispose() {
    widget.ads.removeListener(_load);
    _ad?.dispose().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}
