import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/screens/login_screen.dart';
import 'package:pickup/design/screens/sign_up_screen.dart';
import 'package:pickup/main_design.dart' as design;
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/input_box.dart';
import 'package:pickup/widgets/select_options.dart';
import 'package:pickup/widgets/white_card.dart';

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
      home: const SignUpSampleScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _box(String label) =>
    find.byWidgetPredicate((w) => w is InputBox && w.label == label);
Finder _field(String label) =>
    find.descendant(of: _box(label), matching: find.byType(TextField));
EditableText _editable(WidgetTester tester, String label) => tester.widget(
  find.descendant(of: _box(label), matching: find.byType(EditableText)),
);
Finder _check(String label) =>
    find.byWidgetPredicate((w) => w is CheckOption && w.label == label);
List<bool> _checks(WidgetTester tester) => [
  for (final c in tester.widgetList<CheckOption>(find.byType(CheckOption)))
    c.value,
];
bool _on(WidgetTester tester, String button) =>
    tester.widget<AppButton>(find.widgetWithText(AppButton, button)).onTap !=
    null;

/// 이메일 아래 네 칸이 모두 켜져 있는지. 섞여 있으면 실패한다.
bool _open(WidgetTester tester) {
  final all = {
    for (final label in ['비밀번호', '비밀번호 확인', '이름', '휴대폰번호'])
      tester.widget<TextField>(_field(label)).enabled,
  };
  expect(all, hasLength(1));
  return all.single!;
}

Future<void> _enter(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(_field(label));
  await tester.enterText(_field(label), text);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.pumpAndSettle();
  await tester.tap(what);
  await tester.pumpAndSettle();
}

Future<void> _checkEmail(WidgetTester tester, String email) async {
  await _enter(tester, '이메일', email);
  await _tap(tester, find.text('중복확인'));
}

const _guide = '아이디로 사용할 이메일이에요. 중복확인을 마쳐야 다음 칸을 입력할 수 있어요.';
const _usable = '사용가능한 이메일입니다.';
const _used = '이미 사용 중인 이메일입니다.';
const _required = ['서비스 이용약관', '개인정보 수집·이용', '개인정보 제3자 제공', '만 14세 이상'];
const _optional = ['마케팅 Push 알림', '마케팅 문자(SMS) 수신'];

void main() {
  testWidgets('목록의 「로그인」 묶음에 로그인과 회원가입이 있고 각각 열린다', (tester) async {
    design.main();
    await tester.pumpAndSettle();
    double top(Finder f) => tester.getTopLeft(f).dy;
    double left(String name) => tester
        .getTopLeft(
          find.descendant(
            of: find.widgetWithText(ListTile, name),
            matching: find.text(name),
          ),
        )
        .dx;
    final heading = find.text('로그인').first;
    expect(
      find.ancestor(of: heading, matching: find.byType(ListTile)),
      findsNothing,
    );
    expect(top(heading), greaterThan(top(find.text('컴포넌트'))));
    expect(top(heading), lessThan(top(find.text('회원가입'))));
    expect(left('회원가입'), left('로그인'));
    expect(left('회원가입'), greaterThan(left('컴포넌트')));
    expect(left('컴포넌트'), left('스플래시'));

    for (final (name, type) in [
      ('로그인', LoginSampleScreen),
      ('회원가입', SignUpSampleScreen),
    ]) {
      await tester.tap(find.widgetWithText(ListTile, name));
      await tester.pumpAndSettle();
      expect(find.byType(type), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(type), findsNothing);
    }
    // 머리줄의 뒤로가기로도 돌아온다.
    await tester.tap(find.text('회원가입'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('뒤로가기'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpSampleScreen), findsNothing);
  });

  testWidgets('자리와 크기가 시안과 같다', (tester) async {
    await tester.runAsync(
      () =>
          (FontLoader(AppText.family)..addFont(
                rootBundle.load('assets/fonts/Pretendard-Regular.otf'),
              ))
              .load(),
    );
    await _show(tester, size: const Size(375, 1700));
    Rect card(int i) => tester.getRect(find.byType(WhiteCard).at(i));
    // 시안에서 가짜 상태바 54 를 뺀 자리.
    expect(card(0), const Rect.fromLTWH(22, 76, 331, 249));
    expect(card(1), const Rect.fromLTWH(22, 333, 331, 232));
    // 인증번호가 없어 이름과 휴대폰번호만 있다(비밀번호 카드와 같은 높이).
    expect(card(2), const Rect.fromLTWH(22, 573, 331, 232));
    expect(card(3), const Rect.fromLTWH(22, 813, 331, 400));
    expect(
      tester.getRect(find.widgetWithText(AppButton, '회원가입')),
      const Rect.fromLTWH(22, 1233, 331, 52),
    );
  });

  testWidgets('처음에는 비어 있고 이메일 칸만 켜져 있다', (tester) async {
    await _show(tester);
    expect(find.byType(InputBox), findsNWidgets(5));
    for (final field in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(field.controller!.text, isEmpty);
    }
    expect(_checks(tester), everyElement(isFalse));
    expect(_open(tester), isFalse);
    expect(_on(tester, '중복확인'), isFalse);
    expect(_on(tester, '회원가입'), isFalse);
    expect(find.text(_guide), findsOneWidget);
    for (final label in ['비밀번호', '비밀번호 확인']) {
      expect(tester.widget<InputBox>(_box(label)).hint, '영문+숫자+특수문자 8~20자');
      expect(_editable(tester, label).obscureText, isTrue);
    }
    for (final box in tester.widgetList<InputBox>(find.byType(InputBox))) {
      expect(box.required, isTrue, reason: box.label);
    }
    // 하위 화면의 머리줄은 뒤로가기와 화면명만 있다(NAV-01).
    expect(find.bySemanticsLabel('뒤로가기'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^장바구니')), findsNothing);
    expect(find.textContaining('인증번호'), findsNothing);
  });

  testWidgets('이메일: 사용할 수 있어야 아래 칸이 켜지고 고치면 다시 확인한다', (tester) async {
    await _show(tester);
    await _enter(tester, '이메일', 'whale');
    expect(_on(tester, '중복확인'), isFalse);

    await _checkEmail(tester, 'Haeun.lee@gmail.com');
    expect(find.text(_used), findsOneWidget);
    expect(tester.widget<InputBox>(_box('이메일')).error, _used);
    expect(_open(tester), isFalse);

    await _enter(tester, '이메일', 'whale@example.com');
    expect(find.text(_used), findsNothing);
    expect(tester.widget<InputBox>(_box('이메일')).error, isNull);
    expect(_open(tester), isFalse);
    await _tap(tester, find.text('중복확인'));
    expect(find.text(_usable), findsOneWidget);
    expect(_open(tester), isTrue);

    await _enter(tester, '이메일', 'whale2@example.com');
    expect(find.text(_usable), findsNothing);
    expect(find.text(_guide), findsOneWidget);
    expect(_open(tester), isFalse);
  });

  testWidgets('비밀번호: 두 값이 같을 때만 일치 표시가 보인다', (tester) async {
    await _show(tester);
    await _checkEmail(tester, 'whale@example.com');
    final match = find.text('비밀번호 확인 일치 ✓');
    expect(match, findsNothing);
    await _enter(tester, '비밀번호', 'whale123!');
    await _enter(tester, '비밀번호 확인', 'whale123');
    expect(match, findsNothing);
    await _enter(tester, '비밀번호 확인', 'whale123!');
    expect(match, findsOneWidget);
    await _enter(tester, '비밀번호', 'whale1234!');
    expect(match, findsNothing);

    await _tap(tester, find.bySemanticsLabel('비밀번호 확인 보기'));
    expect(_editable(tester, '비밀번호 확인').obscureText, isFalse);
    expect(_editable(tester, '비밀번호').obscureText, isTrue);
  });

  testWidgets('[회원가입] 은 모든 조건을 채웠을 때만 켜진다', (tester) async {
    await _show(tester);
    await _checkEmail(tester, 'whale@example.com');
    await _enter(tester, '비밀번호', 'whale123!');
    await _enter(tester, '비밀번호 확인', 'whale123!');
    await _enter(tester, '이름', '홍길동');
    await _enter(tester, '휴대폰번호', '01012345678');
    expect(_on(tester, '회원가입'), isFalse);
    for (final label in _required) {
      expect(_on(tester, '회원가입'), isFalse, reason: label);
      await _tap(tester, _check(label));
    }
    // 선택 약관은 없어도 된다.
    expect(_on(tester, '회원가입'), isTrue);

    for (final label in _required) {
      await _tap(tester, _check(label));
      expect(_on(tester, '회원가입'), isFalse, reason: label);
      await _tap(tester, _check(label));
    }
    for (final (label, good) in [('이름', '홍길동'), ('휴대폰번호', '01012345678')]) {
      await _enter(tester, label, ' ');
      expect(_on(tester, '회원가입'), isFalse, reason: label);
      await _enter(tester, label, good);
      expect(_on(tester, '회원가입'), isTrue, reason: label);
    }
    // 두 값이 같아도 규칙에 맞지 않으면 꺼진다.
    for (final (password, ok) in [
      ('wha123!', false),
      ('whale1234', false),
      ('whalewhale!', false),
      ('12345678!', false),
      ('whale 123!', false),
      ('whale123!whale123!wh1', false),
      ('whale123!whale123!wh', true),
      ('whale12!', true),
    ]) {
      await _enter(tester, '비밀번호', password);
      await _enter(tester, '비밀번호 확인', password);
      expect(_on(tester, '회원가입'), ok, reason: password);
    }
    await _enter(tester, '비밀번호 확인', 'whale13!');
    expect(_on(tester, '회원가입'), isFalse);
    await _enter(tester, '비밀번호 확인', 'whale12!');

    // 눌러도 실제 가입과 이동은 없다.
    await _tap(tester, find.widgetWithText(AppButton, '회원가입'));
    expect(find.byType(SignUpSampleScreen), findsOneWidget);
    await _enter(tester, '이메일', 'whale3@example.com');
    expect(_on(tester, '회원가입'), isFalse);
  });

  testWidgets('키보드 종류 · 다음과 완료 · 자동 완성', (tester) async {
    await _show(tester);
    // 확인하기 전에는 완료로 키보드를 내린다.
    await _enter(tester, '이메일', 'whale@example.com');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    await _tap(tester, find.text('중복확인'));
    for (final (label, type, hint) in [
      ('이메일', TextInputType.emailAddress, AutofillHints.email),
      ('비밀번호', TextInputType.text, AutofillHints.newPassword),
      ('비밀번호 확인', TextInputType.text, AutofillHints.newPassword),
      ('이름', TextInputType.name, AutofillHints.name),
      ('휴대폰번호', TextInputType.phone, AutofillHints.telephoneNumber),
    ]) {
      expect(_editable(tester, label).keyboardType, type, reason: label);
      expect(_editable(tester, label).autofillHints, contains(hint));
    }
    // 「다음」은 사이의 버튼을 건너뛰고 다음 입력칸으로 간다.
    await tester.showKeyboard(_field('이메일'));
    for (final label in ['비밀번호', '비밀번호 확인', '이름', '휴대폰번호']) {
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(
        _editable(tester, label).focusNode.hasFocus,
        isTrue,
        reason: label,
      );
    }
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('약관: 필수 넷 · 선택 둘, 전체 동의가 함께 켜고 끈다', (tester) async {
    await _show(tester, size: const Size(375, 1700));
    final rows = tester
        .widgetList<CheckOption>(find.byType(CheckOption))
        .toList();
    expect(rows.map((r) => r.label), ['전체 동의', ..._required, ..._optional]);
    expect(rows.map((r) => r.required), [
      null, true, true, true, true, false, false, //
    ]);
    expect(
      [
        for (final r in rows)
          if (r.onView == null) r.label,
      ],
      ['전체 동의', '만 14세 이상'],
    );
    await _tap(tester, find.text('전체 동의'));
    expect(_checks(tester), everyElement(isTrue));
    await _tap(tester, _check('마케팅 Push 알림'));
    expect(_checks(tester), [false, true, true, true, true, false, true]);
    await _tap(tester, _check('마케팅 Push 알림'));
    expect(_checks(tester), everyElement(isTrue));
    // 「보기」는 체크를 바꾸지 않는다.
    await _tap(tester, find.text('보기').first);
    expect(_checks(tester), everyElement(isTrue));
    await _tap(tester, find.text('전체 동의'));
    expect(_checks(tester), everyElement(isFalse));
  });

  testWidgets('작은 폰에서 키보드가 올라와도 입력칸이 보이고 스크롤 · 빈 곳으로 내려간다', (tester) async {
    await _show(tester, size: const Size(320, 568));
    await _checkEmail(tester, 'whale@example.com');
    await tester.showKeyboard(_field('휴대폰번호'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    final field = tester.getRect(_field('휴대폰번호'));
    expect(field.top, greaterThanOrEqualTo(54));
    expect(field.bottom, lessThanOrEqualTo(308));
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.showKeyboard(_field('휴대폰번호'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tapAt(const Offset(8, 200));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('작은 폰에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    await _show(tester, size: const Size(320, 568), text: 2);
    await _checkEmail(tester, 'whale@example.com');
    await _enter(tester, '비밀번호', 'whale123!');
    await _enter(tester, '비밀번호 확인', 'whale123!');
    expect(tester.takeException(), isNull);
  });

  testWidgets('누르는 칸은 44 이상이고 필수 · 오류가 읽힌다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, size: const Size(375, 1700));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    for (final label in ['이메일, 필수', '이름, 필수', '휴대폰번호, 필수', '약관 동의, 필수']) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    expect(find.bySemanticsLabel(RegExp('^필수  서비스 이용약관')), findsOneWidget);
    expect(find.bySemanticsLabel('서비스 이용약관 보기'), findsOneWidget);
    await _checkEmail(tester, 'haeun.lee@gmail.com');
    expect(find.bySemanticsLabel('이메일, 필수, 오류, $_used'), findsOneWidget);
    handle.dispose();
  });
}
