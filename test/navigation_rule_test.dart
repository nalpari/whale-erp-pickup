import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/navigation/screens.dart';

void main() {
  test('화면 코드는 뒤로가기를 직접 다루지 않는다(NAV-18)', () {
    final banned = RegExp(
      r'\bNavigator\b|\bPopScope\b|\bWillPopScope\b|\bBackButton\b|Icons\.arrow_back',
    );
    final found = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !f.path.startsWith('lib/navigation/') &&
            banned.hasMatch(f.readAsStringSync()))
          f.path,
    ];
    expect(found, isEmpty);
  });

  test('탭 첫 화면이 아니면 바로 열었을 때 갈 화면이 있다(NAV-15)', () {
    for (final s in AppScreen.values) {
      expect(s.fallback == null, s.kind == ScreenKind.tabRoot, reason: s.name);
    }
  });
}
