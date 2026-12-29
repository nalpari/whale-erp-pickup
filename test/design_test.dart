import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/design_app.dart';
import 'package:pickup/design/screens/splash_screen.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/pickup_logo.dart';

void main() {
  testWidgets('디자인 가이드 목록에서 스플래시를 열고 뒤로가기로 돌아온다', (tester) async {
    runApp(const DesignApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('스플래시'));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('디자인 가이드'), findsOneWidget);
  });

  testWidgets('스플래시 로고는 폰 크기가 달라도 같은 자리에 온다', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final size in const [Size(320, 568), Size(375, 812), Size(440, 956)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
      final logo = tester.getRect(find.byType(PickupLogo));
      expect(logo.size, const Size(157, 166));
      expect(logo.center.dx, size.width / 2);
      // 시안(812)의 로고 위 338.75 — 화면 가운데에서 67 위
      expect(logo.top, closeTo(size.height / 2 - 67, 1));
    }
  });

  testWidgets('버튼과 본문 글꼴은 Pretendard 다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Material(
          child: Column(
            children: [
              const Text('본문', style: AppText.body),
              AppButton('버튼', onTap: () {}),
            ],
          ),
        ),
      ),
    );
    for (final text in ['본문', '버튼']) {
      final p = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)),
      );
      expect(p.text.style?.fontFamily, AppText.family, reason: text);
    }
  });
}
