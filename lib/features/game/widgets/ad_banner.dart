import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/services/ads/ad_service.dart';

/// The banner at the top of the game screen, above [board] and away from the
/// digits.
///
/// The large banner is shown where it fits into the space a full-width board
/// leaves free, as on most phones; elsewhere the standard one, which takes
/// less from the board. Its place is reserved at its final height, so
/// nothing moves when the ad arrives; without an ad, offline for example, it
/// stays empty.
class BannerAboveBoard extends StatelessWidget {
  const BannerAboveBoard({required this.board, super.key});

  final Widget board;

  /// Keeps the ad at least 16 dp from anything tappable: the app bar
  /// leaves 4 dp below its back button, and [boardPadding] adds 8 dp above
  /// the board.
  static const EdgeInsets bannerPadding = EdgeInsets.only(top: 12, bottom: 8);

  static const EdgeInsets boardPadding = EdgeInsets.fromLTRB(8, 8, 8, 16);

  @override
  Widget build(BuildContext context) {
    final ads = context.watch<AdService>();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final boardHeight = constraints.maxHeight - boardPadding.vertical;
        final fullBoard = min(width - boardPadding.horizontal, boardHeight);
        final largeHeight = ads.largeBannerHeight(width);
        final large =
            largeHeight != null &&
            largeHeight + bannerPadding.vertical <= boardHeight - fullBoard;
        return Column(
          children: [
            Padding(
              padding: bannerPadding,
              child: SizedBox(
                width: width,
                height: large ? largeHeight : AdService.standardBannerHeight,
                child: Center(child: ads.banner(width, large: large)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: boardPadding,
                // The board sits right above the controls, so the thumb
                // travels less between a cell and a digit; spare height on
                // tall screens goes above it.
                child: Align(alignment: Alignment.bottomCenter, child: board),
              ),
            ),
          ],
        );
      },
    );
  }
}
