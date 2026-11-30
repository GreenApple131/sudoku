import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:sudoku/services/ads/ad_service.dart';
import 'package:sudoku/services/ads/ad_unit_ids.dart';

/// The SDK calls that decide when ads may start; tests replace them.
abstract interface class AdsSdk {
  /// Updates the consent information; completes with whether it succeeded.
  Future<bool> requestConsentInfoUpdate();

  /// Whether consent allows requesting ads. Always `false` before the first
  /// [requestConsentInfoUpdate].
  Future<bool> canRequestAds();

  /// Shows the consent form if the user has to answer it.
  Future<void> loadAndShowConsentFormIfRequired();

  /// Whether the user must be able to change their consent later.
  Future<bool> isPrivacyOptionsRequired();

  Future<void> showPrivacyOptionsForm();

  /// Starts the Mobile Ads SDK.
  Future<void> initialize();

  /// The large anchored adaptive banner size for a screen [width] dp wide.
  Future<AdSize?> bannerSize(int width);
}

/// Ads from Google AdMob, with consent gathered by Google's User Messaging
/// Platform (UMP).
class GoogleAdService extends AdService {
  GoogleAdService({this._sdk = const GoogleAdsSdk()});

  final AdsSdk _sdk;

  /// A loaded video older than this is replaced, as it may have expired.
  static const Duration _rewardedLifetime = Duration(hours: 1);

  /// How long the player waits for a video before hearing it is unavailable.
  static const Duration _rewardedWait = Duration(seconds: 10);

  bool _started = false;
  bool _privacyOptionsRequired = false;

  /// Starting the SDK; `null` until consent allows ads.
  Future<void>? _initialization;
  bool _canLoadAds = false;

  /// Large banner sizes by screen width; `null` when none fits.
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
      largeBannerHeight(view.physicalSize.width / view.devicePixelRatio);
    }
    try {
      // Consent is updated on every launch; when the update fails, offline
      // for example, consent from an earlier launch still applies.
      if (await _sdk.requestConsentInfoUpdate()) {
        // Consent from an earlier launch lets ads start before the form.
        await _initializeIfAllowed();
        await _sdk.loadAndShowConsentFormIfRequired();
      }
      await _initializeIfAllowed();
      await _updatePrivacyOptionsRequired();
    } on Object catch (error) {
      debugPrint('Ads: $error');
    }
  }

  /// Starts the SDK once, as soon as consent allows requesting ads.
  Future<void> _initializeIfAllowed() async {
    if (_initialization == null && await _sdk.canRequestAds()) {
      _initialization ??= _initialize();
    }
    await _initialization;
  }

  Future<void> _initialize() async {
    await _sdk.initialize();
    _canLoadAds = true;
    notifyListeners();
    if (_rewardedWanted) _loadRewarded().ignore();
  }

  Future<void> _updatePrivacyOptionsRequired() async {
    final required = await _sdk.isPrivacyOptionsRequired();
    if (required == _privacyOptionsRequired) return;
    _privacyOptionsRequired = required;
    notifyListeners();
  }

  @override
  Future<void> showPrivacyOptions() async {
    try {
      await _sdk.showPrivacyOptionsForm();
      await _initializeIfAllowed();
      await _updatePrivacyOptionsRequired();
    } on Object catch (error) {
      debugPrint('Privacy options: $error');
    }
  }

  @override
  double? largeBannerHeight(double width) {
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
      size = await _sdk.bannerSize(width);
    } on Object catch (error) {
      debugPrint('Banner size: $error');
    }
    _bannerSizes[width] = size;
    notifyListeners();
  }

  @override
  Widget banner(double width, {required bool large}) {
    final key = width.truncate();
    return _Banner(
      key: ValueKey((key, large)),
      ads: this,
      width: key,
      large: large,
    );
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

/// The real SDK.
class GoogleAdsSdk implements AdsSdk {
  const GoogleAdsSdk();

  /// A hashed device ID that the UMP SDK logs on its first request. Building
  /// with `--dart-define=CONSENT_TEST_DEVICE=<id>` shows the consent form on
  /// that device as if it were in the EEA. Ignored in release builds.
  static const String _consentTestDevice = String.fromEnvironment(
    'CONSENT_TEST_DEVICE',
  );

  @override
  Future<bool> requestConsentInfoUpdate() {
    final done = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(consentDebugSettings: _debugSettings()),
      () => done.complete(true),
      (error) {
        debugPrint('Consent update: ${error.message}');
        done.complete(false);
      },
    );
    return done.future;
  }

  ConsentDebugSettings? _debugSettings() {
    if (kReleaseMode || _consentTestDevice.isEmpty) return null;
    return ConsentDebugSettings(
      debugGeography: DebugGeography.debugGeographyEea,
      testIdentifiers: [_consentTestDevice],
    );
  }

  @override
  Future<bool> canRequestAds() => ConsentInformation.instance.canRequestAds();

  @override
  Future<void> loadAndShowConsentFormIfRequired() =>
      ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error != null) debugPrint('Consent form: ${error.message}');
      });

  @override
  Future<bool> isPrivacyOptionsRequired() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  @override
  Future<void> showPrivacyOptionsForm() =>
      ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Privacy options: ${error.message}');
      });

  @override
  Future<void> initialize() => MobileAds.instance.initialize();

  @override
  Future<AdSize?> bannerSize(int width) =>
      AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
}

/// A banner, requested once ads are allowed and its size is known.
class _Banner extends StatefulWidget {
  const _Banner({
    required this.ads,
    required this.width,
    required this.large,
    super.key,
  });

  final GoogleAdService ads;
  final int width;

  /// The large anchored adaptive banner rather than the standard one.
  final bool large;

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
    final size = widget.large
        ? widget.ads._bannerSizes[widget.width]
        : AdSize.banner;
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
