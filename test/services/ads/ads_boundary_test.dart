import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// ROADMAP: all ad logic sits behind one interface in `services/`, so the
/// game runs and is tested without the ad SDK.
void main() {
  test('only services/ads uses the ad SDK', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);

    final users = [
      for (final file in files)
        if (file.readAsStringSync().contains('package:google_mobile_ads/'))
          file.path,
    ];
    expect(users, isNotEmpty);
    for (final path in users) {
      expect(path, startsWith('lib/services/ads/'));
    }
  });
}
