import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/design_app.dart';
import 'package:pickup/design/screens/find_account_screen.dart';
import 'package:pickup/design/screens/login_screen.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/input_box.dart';
import 'package:pickup/widgets/segment_tab.dart';
import 'package:pickup/widgets/white_card.dart';

const _wrong = '인증번호가 일치하지 않습니다.';
const _nobody = '일치하는 회원정보가 없습니다.';
const _done = '비밀번호가 변경되었습니다.';

Future<void> _show(
  WidgetTester tester,
  FindTab tab, {
  Size size = const Size(375, 1200),
  double text = 1,
  bool still = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(text),
          disableAnimations: still,
        ),
        child: app!,
      ),
      home: FindAccountSampleScreen(tab: tab),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _box(String label) =>
    find.byWidgetPredicate((w) => w is InputBox && w.label == label);
Finder _field(String label) =>
    find.descendant(of: _box(label), matching: find.byType(TextField));
InputBox _input(WidgetTester tester, String label) =>
    tester.widget(_box(label));
Finder _button(String text) => find.widgetWithText(AppButton, text);
bool _on(WidgetTester tester, String text) =>
    tester.widget<AppButton>(_button(text)).onTap != null;

Future<void> _enter(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(_field(label));
  await tester.enterText(_field(label), text);
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.pump();
  await tester.tap(what);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _sendSms(
  WidgetTester tester, {
  String name = '홍길동',
  String phone = '010-1234-5678',
}) async {
  await _enter(tester, '이름', name);
  await _enter(tester, '휴대폰번호', phone);
  await _tap(tester, _button('인증번호 발송'));
}

Future<void> _verify(WidgetTester tester, String code) async {
  await _enter(tester, '인증번호', code);
  await _tap(tester, _button('확인'));
}

Future<void> _tab(WidgetTester tester, String label) => _tap(
  tester,
  find.descendant(of: find.byType(SegmentTab), matching: find.text(label)),
);

void main() {
  testWidgets('가이드 목록과 로그인 링크가 해당 탭을 연다', (tester) async {
    runApp(const DesignApp());
    await tester.pumpAndSettle();
    for (final (link, index) in [('아이디', 0), ('비밀번호', 1)]) {
      await tester.tap(find.widgetWithText(ListTile, '$link 찾기'));
      await tester.pumpAndSettle();
      expect(tester.widget<SegmentTab>(find.byType(SegmentTab)).index, index);
      expect(find.bySemanticsLabel(RegExp('^장바구니')), findsNothing);
      await tester.tap(find.bySemanticsLabel('뒤로가기'));
      await tester.pumpAndSettle();
      expect(find.byType(FindAccountSampleScreen), findsNothing);
    }
    await tester.tap(find.widgetWithText(ListTile, '로그인'));
    await tester.pumpAndSettle();
    for (final (link, index) in [('아이디', 0), ('비밀번호', 1)]) {
      await tester.tap(find.text('$link 찿기'));
      await tester.pumpAndSettle();
      expect(tester.widget<SegmentTab>(find.byType(SegmentTab)).index, index);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LoginSampleScreen), findsOneWidget);
    }
  });

  testWidgets('아이디 찾기: 발송 · 틀린 번호 · 결과', (tester) async {
    await _show(tester, FindTab.id);
    for (final b in ['인증번호 발송', '확인', '아이디 찾기']) {
      expect(_on(tester, b), isFalse, reason: b);
    }
    expect(_input(tester, '인증번호').enabled, isFalse);
    expect(find.text(_wrong), findsNothing);
    expect(find.text('찾은 아이디'), findsNothing);

    await _enter(tester, '휴대폰번호', '010-1234-5678');
    expect(_input(tester, '휴대폰번호').controller!.text, '01012345678');
    expect(_on(tester, '인증번호 발송'), isFalse);
    await _sendSms(tester);
    expect(_input(tester, '인증번호').enabled, isTrue);
    expect(find.text('3:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('2:59'), findsOneWidget);

    await _enter(tester, '인증번호', '123');
    expect(_on(tester, '확인'), isFalse);
    await _verify(tester, '1234');
    expect(find.text(_wrong), findsOneWidget);
    expect(_input(tester, '인증번호').error, _wrong);
    expect(_on(tester, '아이디 찾기'), isFalse);
    await _enter(tester, '인증번호', '5678');
    expect(find.text(_wrong), findsNothing);
    await _tap(tester, _button('확인'));
    expect(_input(tester, '인증번호').timeLeft, isNull);
    await _tap(tester, _button('아이디 찾기'));
    expect(find.text('찾은 아이디'), findsOneWidget);
    expect(find.text('kj***@naver.com'), findsOneWidget);

    // 이름을 고치면 결과가 사라지고, 휴대폰번호를 고치면 다시 인증한다.
    await _enter(tester, '이름', '김하은');
    expect(find.text('찾은 아이디'), findsNothing);
    await _tap(tester, _button('아이디 찾기'));
    expect(find.text(_nobody), findsOneWidget);
    await _enter(tester, '휴대폰번호', '01099998888');
    expect(find.text(_nobody), findsNothing);
    expect(_on(tester, '아이디 찾기'), isFalse);
    expect(_input(tester, '인증번호').controller!.text, isEmpty);
  });

  testWidgets('시간이 끝나면 다시 보내야 한다', (tester) async {
    await _show(tester, FindTab.id);
    await _sendSms(tester);
    await _enter(tester, '인증번호', '5678');
    expect(_on(tester, '확인'), isTrue);
    await tester.pump(const Duration(minutes: 3));
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('0:00'), findsOneWidget);
    expect(_on(tester, '확인'), isFalse);
    expect(_input(tester, '인증번호').enabled, isFalse);
    await _tap(tester, _button('인증번호 발송'));
    expect(find.text('3:00'), findsOneWidget);
    expect(_input(tester, '인증번호').controller!.text, isEmpty);
    await _verify(tester, '5678');
    expect(_on(tester, '아이디 찾기'), isTrue);
  });

  testWidgets('다시 보내면 시간이 처음부터 한 번씩만 줄어든다', (tester) async {
    await _show(tester, FindTab.id);
    await _sendSms(tester);
    await tester.pump(const Duration(seconds: 30));
    await _tap(tester, _button('인증번호 발송'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('2:59'), findsOneWidget);
  });

  testWidgets('비밀번호 찾기: 인증 · 규칙 · 일치 · 변경', (tester) async {
    await _show(tester, FindTab.password);
    await _enter(tester, '이메일 (아이디)', 'whale');
    expect(_on(tester, '인증번호 발송'), isFalse);
    // 가입하지 않은 이메일도 똑같이 보낸다.
    await _enter(tester, '이메일 (아이디)', 'nobody@example.com');
    await _tap(tester, _button('인증번호 발송'));
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text(_nobody), findsNothing);
    await _verify(tester, '123456');
    expect(find.text(_wrong), findsOneWidget);
    expect(_input(tester, '새 비밀번호').enabled, isFalse);
    await _verify(tester, '567890');
    expect(_input(tester, '새 비밀번호').enabled, isTrue);
    expect(_input(tester, '비밀번호 확인').enabled, isTrue);

    for (final (password, confirm, ok) in [
      ('whale1234', 'whale1234', false),
      ('whale12!', 'whale12@', false),
      ('whale12!', 'whale12!', true),
    ]) {
      await _enter(tester, '새 비밀번호', password);
      await _enter(tester, '비밀번호 확인', confirm);
      expect(_on(tester, '변경'), ok, reason: '$password $confirm');
    }
    expect(find.text('비밀번호 확인 일치 ✓'), findsOneWidget);
    await _tap(tester, _button('변경'));
    expect(find.text(_done), findsOneWidget);
    expect(find.text('비밀번호 확인 일치 ✓'), findsNothing);
    expect(_on(tester, '변경'), isFalse);
    expect(_input(tester, '새 비밀번호').enabled, isFalse);

    await _enter(tester, '이메일 (아이디)', 'other@example.com');
    expect(find.text(_done), findsNothing);
    expect(_on(tester, '변경'), isFalse);
  });

  testWidgets('탭을 오가도 값과 남은 시간이 이어지고, 떠나면 타이머가 멈춘다', (tester) async {
    await _show(tester, FindTab.id);
    await _sendSms(tester);
    await _enter(tester, '인증번호', '12');
    await _tab(tester, '비밀번호 찾기');
    expect(_box('이름'), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
    await _enter(tester, '이메일 (아이디)', 'whale@example.com');
    await tester.pump(const Duration(seconds: 10));
    await _tab(tester, '아이디 찾기');
    expect(find.text('홍길동'), findsOneWidget);
    expect(_input(tester, '인증번호').controller!.text, '12');
    expect(
      _input(tester, '인증번호').timeLeft,
      lessThanOrEqualTo(const Duration(minutes: 2, seconds: 50)),
    );
    await _tab(tester, '비밀번호 찾기');
    expect(find.text('whale@example.com'), findsOneWidget);
    // 남은 타이머가 있으면 테스트가 실패한다.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('자리와 크기가 시안과 같다', (tester) async {
    await tester.runAsync(
      () =>
          (FontLoader(AppText.family)..addFont(
                rootBundle.load('assets/fonts/Pretendard-Regular.otf'),
              ))
              .load(),
    );
    // 시안에서 가짜 상태바 54 를 뺀 자리.
    await _show(tester, FindTab.id);
    await _sendSms(tester);
    await _verify(tester, '1234');
    expect(
      tester.getRect(find.byType(SegmentTab)),
      const Rect.fromLTWH(22, 76, 331, 58),
    );
    expect(
      tester.getRect(find.byType(WhiteCard)),
      const Rect.fromLTWH(22, 154, 331, 482),
    );
    expect(
      tester.getRect(_button('확인')),
      const Rect.fromLTWH(43, 518, 289, 52),
    );
    expect(tester.getTopLeft(find.text(_wrong)), const Offset(43, 582));
    expect(
      tester.getRect(_button('아이디 찾기')),
      const Rect.fromLTWH(22, 656, 331, 52),
    );
    await _verify(tester, '5678');
    await _tap(tester, _button('아이디 찾기'));
    expect(tester.getSize(find.byType(WhiteCard).last), const Size(331, 135));

    await tester.pumpWidget(const SizedBox());
    await _show(tester, FindTab.password);
    await _enter(tester, '이메일 (아이디)', 'whale@example.com');
    await _tap(tester, _button('인증번호 발송'));
    await _verify(tester, '123456');
    // 시안에 없는 [인증번호 발송] 60 만큼 길다.
    expect(
      tester.getRect(find.byType(WhiteCard)),
      const Rect.fromLTWH(22, 154, 331, 519 + 60),
    );
  });

  testWidgets('작은 폰에서 키보드와 결과가 가려지지 않는다', (tester) async {
    await _show(tester, FindTab.id, size: const Size(320, 568), still: true);
    await _sendSms(tester);
    await tester.showKeyboard(_field('인증번호'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field('인증번호')).bottom, lessThanOrEqualTo(308));
    tester.view.viewInsets = FakeViewPadding.zero;
    await _verify(tester, '5678');
    await _tap(tester, _button('아이디 찾기'));
    expect(
      tester.getRect(find.byType(WhiteCard).last).bottom,
      lessThanOrEqualTo(568),
    );
  });

  testWidgets('오류와 결과를 낭독기가 바로 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, FindTab.id);
    await _sendSms(tester);
    await _verify(tester, '1234');
    expect(
      tester.getSemantics(find.text(_wrong)),
      isSemantics(label: _wrong, isLiveRegion: true),
    );
    await _verify(tester, '5678');
    await _tap(tester, _button('아이디 찾기'));
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^찾은 아이디'))),
      isSemantics(label: '찾은 아이디, kj***@naver.com', isLiveRegion: true),
    );
    handle.dispose();
  });

  for (final tab in FindTab.values) {
    testWidgets('$tab 작은 폰 2배 글자, 누르는 칸 44', (tester) async {
      final handle = tester.ensureSemantics();
      await _show(tester, tab, size: const Size(320, 568), text: 2);
      expect(tester.takeException(), isNull);
      await _show(tester, tab);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  }
}
