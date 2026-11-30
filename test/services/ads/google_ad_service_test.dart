import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:sudoku/services/ads/google_ad_service.dart';

/// The consent side of the SDK: a user who has or has not consented before,
/// and who does or does not consent in the form.
class FakeSdk implements AdsSdk {
  FakeSdk({
    this.online = true,
    this.consented = false,
    this.consentsInForm = true,
    this.privacyOptionsRequired = false,
    this.bannerHeight = 120,
  });

  /// Whether the consent information can be updated.
  bool online;

  /// Whether consent allows ads, from an earlier launch or the form.
  bool consented;

  /// What the user answers when the form is shown.
  bool consentsInForm;

  bool privacyOptionsRequired;
  int? bannerHeight;

  /// Fails every call when set, like a broken platform channel.
  Error? error;

  final List<String> log = [];
  bool _updated = false;

  void _record(String call) {
    log.add(call);
    if (error case final error?) throw error;
  }

  @override
  Future<bool> requestConsentInfoUpdate() async {
    _record('update');
    _updated = online;
    return online;
  }

  @override
  Future<bool> canRequestAds() async {
    _record('canRequestAds');
    return consented;
  }

  @override
  Future<void> loadAndShowConsentFormIfRequired() async {
    _record('form');
    // The form appears only to users who have not answered it yet.
    if (_updated && !consented) consented = consentsInForm;
  }

  @override
  Future<bool> isPrivacyOptionsRequired() async {
    _record('privacyOptionsRequired');
    return privacyOptionsRequired;
  }

  @override
  Future<void> showPrivacyOptionsForm() async {
    _record('privacyOptionsForm');
    consented = consentsInForm;
  }

  @override
  Future<void> initialize() async => _record('initialize');

  @override
  Future<AdSize?> bannerSize(int width) async {
    _record('bannerSize $width');
    final height = bannerHeight;
    return height == null ? null : AdSize(width: width, height: height);
  }
}

void main() {
  // The service reads the screen width from the binding.
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeSdk sdk;
  late GoogleAdService ads;

  void create(FakeSdk fake) {
    sdk = fake;
    ads = GoogleAdService(sdk: fake);
  }

  /// The calls about consent and starting the SDK, without banner sizes.
  List<String> consentLog() =>
      sdk.log.where((call) => !call.startsWith('bannerSize')).toList();

  test('creating the service touches no SDK, so it costs the start '
      'nothing', () {
    create(FakeSdk());
    expect(sdk.log, isEmpty);
  });

  group('on launch', () {
    test('a new user is asked first; ads start only after consent', () async {
      create(FakeSdk());

      await ads.start();

      expect(consentLog(), [
        'update',
        'canRequestAds',
        'form',
        'canRequestAds',
        'initialize',
        'privacyOptionsRequired',
      ]);
    });

    test('a returning user gets ads right away, without waiting for the '
        'form', () async {
      create(FakeSdk(consented: true));

      await ads.start();

      expect(consentLog(), [
        'update',
        'canRequestAds',
        'initialize',
        'form',
        'privacyOptionsRequired',
      ]);
    });

    test(
      'without consent the SDK never starts and no video is requested',
      () async {
        create(FakeSdk(consentsInForm: false));

        await ads.start();

        expect(consentLog(), isNot(contains('initialize')));
        expect(await ads.prepareRewarded(), isFalse);
      },
    );

    test('offline, consent from an earlier launch still applies', () async {
      create(FakeSdk(online: false, consented: true));

      await ads.start();

      expect(consentLog(), [
        'update',
        'canRequestAds',
        'initialize',
        'privacyOptionsRequired',
      ]);
    });

    test('offline on the first launch, ads do not start', () async {
      create(FakeSdk(online: false));

      await ads.start();

      expect(consentLog(), isNot(contains('form')));
      expect(consentLog(), isNot(contains('initialize')));
    });

    test('runs once however often it is called', () async {
      create(FakeSdk());

      await Future.wait([ads.start(), ads.start()]);
      await ads.start();

      expect(consentLog().where((call) => call == 'update'), hasLength(1));
      expect(consentLog().where((call) => call == 'initialize'), hasLength(1));
    });

    test('a failing SDK does not break the app', () async {
      create(FakeSdk()..error = StateError('channel closed'));

      await expectLater(ads.start(), completes);
      expect(ads.privacyOptionsRequired, isFalse);
    });
  });

  group('privacy options', () {
    test('are offered when the SDK requires them', () async {
      create(FakeSdk(privacyOptionsRequired: true));
      var notified = 0;
      ads.addListener(() => notified++);
      expect(ads.privacyOptionsRequired, isFalse);

      await ads.start();

      expect(ads.privacyOptionsRequired, isTrue);
      expect(notified, greaterThan(0));
    });

    test('are not offered otherwise', () async {
      create(FakeSdk());
      await ads.start();
      expect(ads.privacyOptionsRequired, isFalse);
    });

    test('show the form, then start ads if the user now consents', () async {
      create(FakeSdk(consentsInForm: false, privacyOptionsRequired: true));
      await ads.start();
      expect(consentLog(), isNot(contains('initialize')));

      sdk
        ..log.clear()
        ..consentsInForm = true;
      await ads.showPrivacyOptions();

      expect(consentLog(), [
        'privacyOptionsForm',
        'canRequestAds',
        'initialize',
        'privacyOptionsRequired',
      ]);
    });
  });

  group('banner height', () {
    test('is measured once per width and then known', () async {
      create(FakeSdk());
      var notified = 0;
      ads.addListener(() => notified++);

      expect(ads.largeBannerHeight(411.4), isNull);
      expect(ads.largeBannerHeight(411.9), isNull);
      await pumpEventQueue();

      expect(ads.largeBannerHeight(411.4), 120);
      expect(sdk.log.where((call) => call == 'bannerSize 411'), hasLength(1));
      expect(notified, 1);
    });

    test('is null when no banner fits', () async {
      create(FakeSdk(bannerHeight: null));
      ads.largeBannerHeight(320);
      await pumpEventQueue();
      expect(ads.largeBannerHeight(320), isNull);
    });

    test('is measured on launch for the screen width', () async {
      final view =
          TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView!;
      final width = (view.physicalSize.width / view.devicePixelRatio)
          .truncate();
      create(FakeSdk());

      await ads.start();

      expect(sdk.log.first, 'bannerSize $width');
      expect(ads.largeBannerHeight(width.toDouble()), 120);
    });
  });
}
