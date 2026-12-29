import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/design_app.dart';
import 'package:pickup/design/screens/sign_up_done_screen.dart';
import 'package:pickup/design/screens/sign_up_screen.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/pickup_logo.dart';
import 'package:pickup/widgets/white_card.dart';

Future<void> _show(
  WidgetTester tester, {
  Size size = const Size(375, 812),
  double text = 1,
  Widget screen = const SignUpDoneSampleScreen(),
}) async {
  await tester.runAsync(
    () => (FontLoader(
      AppText.family,
    )..addFont(rootBundle.load('assets/fonts/Pretendard-Regular.otf'))).load(),
  );
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(text)),
        child: app!,
      ),
      home: screen,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, String name) async {
  runApp(const DesignApp());
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, name));
  await tester.pumpAndSettle();
}

/// 회원가입을 열어 모두 입력하고 [회원가입] 을 누른다.
Future<void> _signUp(WidgetTester tester) async {
  await _open(tester, '회원가입');
  Future<void> tap(Finder what) async {
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Future<void> enter(int i, String text) async {
    await tester.enterText(find.byType(TextField).at(i), text);
    await tester.pumpAndSettle();
  }

  await enter(0, ' whale@example.com ');
  await tap(find.text('중복확인'));
  await enter(1, 'whale123!');
  await enter(2, 'whale123!');
  await enter(3, '김고래');
  await enter(4, '01098765432');
  await tap(find.text('전체 동의'));
  await tap(find.widgetWithText(AppButton, '회원가입'));
}

void main() {
  testWidgets('자리와 크기가 시안과 같고 값의 시작선이 하나다', (tester) async {
    await _show(tester);
    // 시안에서 가짜 상태바 54 를 뺀 자리.
    expect(
      tester.getRect(find.byType(PickupLogo)),
      const Rect.fromLTWH(127, 118, 121, 116),
    );
    expect(
      tester.getRect(find.text('회원가입이 완료되었습니다.')),
      const Rect.fromLTWH(22, 266, 331, 28),
    );
    expect(
      tester.getRect(find.byType(WhiteCard)),
      const Rect.fromLTWH(22, 314, 331, 141),
    );
    expect(
      tester.getRect(find.byType(AppButton)),
      const Rect.fromLTWH(22, 475, 331, 52),
    );
    for (final value in ['kj12345@naver.com', '홍길동', '0102345789']) {
      expect(tester.getTopLeft(find.text(value)).dx, 132, reason: value);
    }
    // 머리줄은 제목만 있다.
    expect(find.text('회원가입 완료'), findsOneWidget);
    expect(find.bySemanticsLabel('뒤로가기'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^장바구니')), findsNothing);
  });

  testWidgets('긴 이메일 · 작은 폰 · 글자 2배에서 잘리거나 넘치지 않는다', (tester) async {
    const email = 'a.very.long.address.for.whale.pickup@customer.example.co.kr';
    for (final text in [1.0, 2.0]) {
      await _show(
        tester,
        size: const Size(320, 568),
        text: text,
        screen: const SignUpDoneSampleScreen(email: email),
      );
      expect(tester.takeException(), isNull);
      final card = tester.getRect(find.byType(WhiteCard));
      final value = tester.getRect(find.text(email));
      expect(value.right, lessThanOrEqualTo(card.right - 18));
      expect(value.height, greaterThan(23 * text));
      expect(tester.getTopLeft(find.text('홍길동')).dx, value.left);
      expect(tester.getTopLeft(find.text('0102345789')).dx, value.left);
      await tester.ensureVisible(find.byType(AppButton));
      await tester.pumpAndSettle();
      expect(find.text('홈 화면으로 이동').hitTestable(), findsOneWidget);
    }
  });

  testWidgets('낭독기는 이름과 값을 함께 읽고 누르는 칸은 44 이상이다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester);
    expect(find.bySemanticsLabel('이메일\nkj12345@naver.com'), findsOneWidget);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('목록에서 열면 예시 값이고 [홈 화면으로 이동] 은 목록으로 간다', (tester) async {
    await _open(tester, '회원가입 완료');
    expect(find.text('kj12345@naver.com'), findsOneWidget);
    await tester.tap(find.text('홈 화면으로 이동'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpDoneSampleScreen), findsNothing);
    expect(find.text('디자인 가이드'), findsOneWidget);
  });

  testWidgets('[회원가입] 은 입력한 값으로 완료 화면을 열고 뒤로 가면 목록이다', (tester) async {
    await _signUp(tester);
    expect(find.byType(SignUpDoneSampleScreen), findsOneWidget);
    expect(find.byType(SignUpSampleScreen, skipOffstage: false), findsNothing);
    for (final value in ['whale@example.com', '김고래', '01098765432']) {
      expect(find.text(value), findsOneWidget);
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SignUpDoneSampleScreen), findsNothing);
    expect(find.byType(SignUpSampleScreen), findsNothing);
    expect(find.text('디자인 가이드'), findsOneWidget);
  });

  testWidgets('이어진 완료 화면의 [홈 화면으로 이동] 도 목록으로 간다', (tester) async {
    await _signUp(tester);
    await tester.tap(find.text('홈 화면으로 이동'));
    await tester.pumpAndSettle();
    expect(find.text('디자인 가이드'), findsOneWidget);
  });
}
