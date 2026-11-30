import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Android's 48×48 dp tap target guideline that skips nodes inside
/// [excluded], given in physical pixels.
///
/// README allows the board's cells to be smaller than 48 dp.
class _TapTargetGuideline extends MinimumTapTargetGuideline {
  const _TapTargetGuideline(this.excluded)
    : super(
        size: const Size(48, 48),
        link: 'https://support.google.com/accessibility/android/answer/7101858',
      );

  final Rect? excluded;

  @override
  bool shouldSkipNode(SemanticsNode node) {
    if (super.shouldSkipNode(node)) return true;
    final area = excluded;
    if (area == null) return false;
    var rect = node.rect;
    for (SemanticsNode? current = node; current != null;) {
      if (current.transform case final transform?) {
        rect = MatrixUtils.transformRect(transform, rect);
      }
      current = current.parent;
    }
    final bounds = area.inflate(1);
    return bounds.contains(rect.topLeft) && bounds.contains(rect.bottomRight);
  }
}

/// Expects every tappable node on screen to be at least 48×48 dp, except
/// the ones inside [except].
Future<void> expectTapTargets(WidgetTester tester, {Finder? except}) async {
  Rect? excluded;
  if (except != null && except.evaluate().isNotEmpty) {
    final rect = tester.getRect(except);
    final ratio = tester.view.devicePixelRatio;
    excluded = Rect.fromLTRB(
      rect.left * ratio,
      rect.top * ratio,
      rect.right * ratio,
      rect.bottom * ratio,
    );
  }
  await expectLater(tester, meetsGuideline(_TapTargetGuideline(excluded)));
}
