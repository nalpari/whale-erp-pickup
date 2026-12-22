import 'package:flutter_test/flutter_test.dart';

import 'package:pickup/main.dart';

void main() {
  testWidgets('앱이 뜨고 앱 이름을 보인다', (tester) async {
    await tester.pumpWidget(const PickupApp());
    expect(find.text('웨일ERP 픽업'), findsOneWidget);
  });
}
