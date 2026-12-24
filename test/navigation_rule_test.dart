import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/navigation/screens.dart';

void main() {
  test('탭 첫 화면이 아니면 바로 열었을 때 갈 화면이 있다(NAV-15)', () {
    for (final s in AppScreen.values) {
      expect(s.fallback == null, s.kind == ScreenKind.tabRoot, reason: s.name);
    }
  });
}
