import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_ads.dart';
import 'helpers/pump_app.dart';

void main() {
  testWidgets('asks for ad consent once per launch', (tester) async {
    final ads = FakeAdService();
    await pumpApp(tester, ads: ads);
    expect(ads.starts, 1);

    // A new theme rebuilds the whole app.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('theme-dark')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(ads.starts, 1);
  });
}
