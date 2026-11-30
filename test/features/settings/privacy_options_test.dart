import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_ads.dart';
import '../../helpers/pump_app.dart';

final privacyOptions = find.byKey(const ValueKey('privacy-options'));

Future<void> openSettings(
  WidgetTester tester, {
  String label = 'Settings',
}) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> scrollToEnd(WidgetTester tester) async {
  await tester.drag(find.byType(ListView), const Offset(0, -2000));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('hidden where the law does not require it', (tester) async {
    await pumpApp(tester, ads: FakeAdService());
    await openSettings(tester);
    await scrollToEnd(tester);

    expect(privacyOptions, findsNothing);
  });

  testWidgets('shown where required; opens the consent form', (tester) async {
    final ads = FakeAdService(privacyOptionsRequired: true);
    await pumpApp(tester, ads: ads);
    await openSettings(tester);
    await scrollToEnd(tester);

    expect(find.text('Privacy options'), findsOneWidget);
    expect(find.text('How ads may use your data'), findsOneWidget);
    await tester.tap(privacyOptions);
    await tester.pumpAndSettle();

    expect(ads.privacyOptionsShown, 1);
  });

  testWidgets('appears as soon as the requirement becomes known', (
    tester,
  ) async {
    final ads = FakeAdService();
    await pumpApp(tester, ads: ads);
    await openSettings(tester);

    ads.privacyOptionsRequired = true;
    await tester.pumpAndSettle();
    await scrollToEnd(tester);

    expect(privacyOptions, findsOneWidget);
  });

  testWidgets('is translated into Ukrainian', (tester) async {
    await pumpApp(
      tester,
      locale: const Locale('uk'),
      ads: FakeAdService(privacyOptionsRequired: true),
    );
    await openSettings(tester, label: 'Налаштування');
    await scrollToEnd(tester);

    expect(find.text('Параметри конфіденційності'), findsOneWidget);
    expect(
      find.text('Як реклама може використовувати ваші дані'),
      findsOneWidget,
    );
  });
}
