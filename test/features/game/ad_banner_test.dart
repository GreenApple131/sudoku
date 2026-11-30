import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/game/widgets/action_bar.dart';
import 'package:sudoku/features/game/widgets/ad_banner.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/game/widgets/number_pad.dart';
import 'package:sudoku/services/ads/ad_service.dart';

import '../../helpers/fake_ads.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/pump_game.dart';
import '../../helpers/puzzles.dart';

const pixel8Pro = Size(448, 998);
const compactPhone = Size(360, 640);

final banner = find.byKey(FakeAdService.bannerKey);

/// The space reserved for the banner, whether or not an ad is in it.
Rect bannerPlace(WidgetTester tester) => tester.getRect(
  find
      .descendant(
        of: find.byType(BannerAboveBoard),
        matching: find.byType(SizedBox),
      )
      .first,
);

void main() {
  testWidgets('sits at the top, at least 16 dp from anything tappable', (
    tester,
  ) async {
    tester.view.physicalSize = pixel8Pro * tester.view.devicePixelRatio;
    addTearDown(tester.view.resetPhysicalSize);
    await pumpApp(tester);
    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Easy'));
    await tester.pumpAndSettle();

    final ad = tester.getRect(banner);
    final back = tester.getRect(
      find.descendant(
        of: find.byType(BackButton),
        matching: find.byType(IconButton),
      ),
    );
    final board = tester.getRect(find.byType(Board));
    expect(ad.top - back.bottom, greaterThanOrEqualTo(16));
    expect(board.top - ad.bottom, greaterThanOrEqualTo(16));
    // Far from the digits the thumb reaches for.
    expect(
      tester.getRect(find.byType(NumberPad)).top,
      greaterThan(board.bottom),
    );
    expect(
      tester.getRect(find.byType(ActionBar)).top,
      greaterThan(board.bottom),
    );
  });

  testWidgets('is the large one where it fits above a full-width board', (
    tester,
  ) async {
    final ads = FakeAdService(largeBannerHeightOverride: 150);
    await pumpGame(tester, wikipedia(), size: pixel8Pro, ads: ads);

    expect(ads.lastBannerLarge, isTrue);
    expect(tester.getSize(banner), const Size(448, 150));
    expect(tester.getSize(find.byType(Board)).width, pixel8Pro.width - 16);
  });

  testWidgets('is the standard one where the large one would shrink the '
      'board', (tester) async {
    final ads = FakeAdService(largeBannerHeightOverride: 100);
    await pumpGame(tester, wikipedia(), size: compactPhone, ads: ads);

    expect(ads.lastBannerLarge, isFalse);
    expect(tester.getSize(banner).height, AdService.standardBannerHeight);
  });

  testWidgets('its place is kept while no ad has arrived, so nothing moves '
      'when one does', (tester) async {
    final ads = FakeAdService()..bannerLoaded = false;
    await pumpGame(tester, wikipedia(), size: pixel8Pro, ads: ads);
    expect(banner, findsNothing);
    final place = bannerPlace(tester);
    final board = tester.getRect(find.byType(Board));
    final pad = tester.getRect(find.byType(NumberPad));
    expect(place.height, greaterThan(0));

    ads.bannerLoaded = true;
    await tester.pump();

    expect(banner, findsOneWidget);
    expect(tester.getRect(banner), place);
    expect(tester.getRect(find.byType(Board)), board);
    expect(tester.getRect(find.byType(NumberPad)), pad);
  });

  testWidgets('offline the place stays empty and the game plays on', (
    tester,
  ) async {
    final ads = FakeAdService()..bannerLoaded = false;
    await pumpGame(tester, wikipedia(), size: compactPhone, ads: ads);

    expect(banner, findsNothing);
    expect(bannerPlace(tester).height, AdService.standardBannerHeight);
    await tester.tap(find.byKey(const ValueKey('cell-$firstEmptyCell')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('digit-4')));
    await tester.pump();
    expect(
      tester
          .widget<BoardCell>(find.byKey(const ValueKey('cell-$firstEmptyCell')))
          .value,
      4,
    );
  });
}
