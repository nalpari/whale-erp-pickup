import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/screens/login_screen.dart';
import 'package:pickup/main_design.dart' as design;
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/pickup_logo.dart';
import 'package:pickup/widgets/select_options.dart';

Future<void> _show(
  WidgetTester tester, {
  Size size = const Size(375, 812),
  double text = 1,
}) async {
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
      home: const LoginSampleScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

final _email = find.byType(TextField).first;
final _password = find.byType(TextField).last;
EditableText _editable(WidgetTester tester, Finder field) => tester.widget(
  find.descendant(of: field, matching: find.byType(EditableText)),
);

void main() {
  testWidgets('가이드에서 로그인을 열고 뒤로가기로 돌아온다', (tester) async {
    design.main();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, '로그인'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginSampleScreen), findsOneWidget);
    // 시안의 머리줄은 제목만 있다.
    expect(find.bySemanticsLabel('뒤로가기'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^장바구니')), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LoginSampleScreen), findsNothing);
  });

  testWidgets('자리와 크기가 시안과 같다', (tester) async {
    // 줄바꿈이 글자 너비에 달려 있어 실제 글꼴로 잰다.
    await tester.runAsync(
      () =>
          (FontLoader(AppText.family)..addFont(
                rootBundle.load('assets/fonts/Pretendard-Regular.otf'),
              ))
              .load(),
    );
    await _show(tester);
    // 시안에서 가짜 상태바 54 를 뺀 자리.
    expect(
      tester.getRect(find.byType(PickupLogo)),
      const Rect.fromLTWH(127, 118, 121, 116),
    );
    expect(
      tester.getRect(find.byType(AppButton).first),
      const Rect.fromLTWH(22, 394, 331, 52),
    );
    expect(
      tester.getRect(find.byType(AppButton).last),
      const Rect.fromLTWH(22, 516, 331, 52),
    );
  });

  testWidgets('입력 · 다음 · 완료 · 비밀번호 보기 · 자동 로그인', (tester) async {
    await _show(tester);
    final email = _editable(tester, _email);
    expect(email.controller.text, 'haeun.lee@gmail.com');
    expect(email.keyboardType, TextInputType.emailAddress);
    expect(email.autofillHints, contains(AutofillHints.email));
    expect(
      _editable(tester, _password).autofillHints,
      contains(AutofillHints.password),
    );

    await tester.enterText(_email, 'whale@example.com');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(_editable(tester, _password).focusNode.hasFocus, isTrue);
    await tester.enterText(_password, 'whale1234');
    expect(_editable(tester, _password).obscureText, isTrue);
    await tester.tap(find.bySemanticsLabel('비밀번호 보기'));
    await tester.pumpAndSettle();
    expect(_editable(tester, _password).obscureText, isFalse);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(_editable(tester, _password).focusNode.hasFocus, isFalse);

    await tester.tap(find.text('자동 로그인'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ToggleOption>(find.byType(ToggleOption)).value,
      isTrue,
    );
    for (final text in ['LOGIN', '아이디 찿기', '비밀번호 찿기', 'WHALE ORDER 회원가입']) {
      await tester.tap(find.text(text));
    }
    await tester.pumpAndSettle();
    expect(find.byType(LoginSampleScreen), findsOneWidget);
    expect(find.text('whale@example.com'), findsOneWidget);
  });

  testWidgets('빈 곳을 누르면 키보드가 내려간다', (tester) async {
    await _show(tester);
    await tester.tap(_email);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tapAt(const Offset(187, 700));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('작은 폰에서 키보드가 올라와도 입력칸이 보이고 LOGIN 까지 스크롤된다', (tester) async {
    await _show(tester, size: const Size(320, 568));
    await tester.showKeyboard(_password);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(tester.getRect(_password).bottom, lessThanOrEqualTo(308));
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(AppButton).last).bottom,
      lessThanOrEqualTo(308),
    );
    await tester.ensureVisible(find.text('LOGIN'));
    await tester.pumpAndSettle();
    expect(find.text('LOGIN').hitTestable(), findsOneWidget);
  });

  testWidgets('작은 폰에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    await _show(tester, size: const Size(320, 568), text: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('누르는 칸은 모두 44 이상이고 이름이 있다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
