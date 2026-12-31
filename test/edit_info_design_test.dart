import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/account_rules.dart';
import 'package:pickup/design/sample_member.dart';
import 'package:pickup/design/screens/edit_info_screen.dart';
import 'package:pickup/design/screens/find_account_screen.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_footer.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/bottom_nav.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/input_box.dart';
import 'package:pickup/widgets/input_text.dart';
import 'package:pickup/widgets/layer_popup.dart';
import 'package:pickup/widgets/layer_sheet.dart';
import 'package:pickup/widgets/small_button.dart';
import 'package:pickup/widgets/white_card.dart';

const _list = Text('목록');
const _screen = EditInfoSampleScreen();

/// 가이드처럼 목록 위에 [screen] 을 연다.
Future<void> _open(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(375, 847),
  double text = 1,
}) async {
  await tester.runAsync(() async {
    final font = FontLoader(AppText.family);
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Pretendard-$w.otf'));
    }
    await font.load();
  });
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  appNav.builder = (screen, args) =>
      screen == AppScreen.home ? _list : args! as Widget;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      navigatorKey: appNav.navigatorKey,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(text)),
        child: app!,
      ),
      onGenerateRoute: (_) => null,
      onGenerateInitialRoutes: (_) => appNav.initialRoutes(AppScreen.home),
    ),
  );
  appNav.push<void>(AppScreen.search, args: screen);
  await tester.pumpAndSettle();
}

/// 붙임 문자를 뺀 글로 찾는다.
Finder _text(String text) => find.byWidgetPredicate(
  (w) =>
      w is Text &&
      (w.data ?? w.textSpan!.toPlainText(includeSemanticsLabels: false))
              .replaceAll('\u2060', '') ==
          text,
);

Finder _field(String label) =>
    find.byWidgetPredicate((w) => w is InputBox && w.label == label);

/// 시트의 버튼이 화면의 버튼보다 위에 있다.
Finder _button(String text) =>
    find.byWidgetPredicate((w) => w is AppButton && w.text == text).last;

bool _on(WidgetTester tester, String text) =>
    tester.widget<AppButton>(_button(text)).onTap != null;

Future<void> _press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.enterText(
    find.descendant(of: _field(label), matching: find.byType(TextField)),
    text,
  );
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// 보이는 상태의 안내 문구.
InputNote? _note(WidgetTester tester, String text) => tester
    .widgetList<InputNote>(find.byType(InputNote))
    .where((n) => n.text == text && n.visible)
    .firstOrNull;

/// 안내가 사라질 때까지 기다린다.
Future<void> _toast(WidgetTester tester, String text) async {
  expect(find.text(text), findsOneWidget);
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
  expect(find.text(text), findsNothing);
}

bool _hidden(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(of: _field(label), matching: find.byType(EditableText)),
    )
    .obscureText;

void main() {
  group('내정보 수정', () {
    testWidgets('시안과 자리가 같다', (tester) async {
      await _open(tester, _screen);
      // 시안의 자리에서 가짜 상태바 54 를 뺀다.
      const top = 54.0;
      Rect rect(Finder f) => tester.getRect(f).translate(0, top);
      final card = rect(find.byType(WhiteCard));
      expect((card.left, card.right, card.top), (22, 353, 130));
      expect(card.bottom, closeTo(649, 1.5));
      for (final (label, y) in [
        ('이메일', 180.0),
        ('이름', 374.0),
        ('휴대폰 번호', 471.0),
      ]) {
        final box = rect(_field(label));
        expect(box.bottom, closeTo(y + 52, 1.5), reason: label);
        expect((box.left, box.right), (43, 332));
      }
      for (final (label, y) in [
        ('비밀번호 재설정', 277.0),
        ('변경하기', 531.0),
        ('저장하기', 669.0),
      ]) {
        final box = rect(_button(label));
        expect(box.top, closeTo(y, 1.5), reason: label);
        expect(box.height, 52);
      }
      // 누르는 칸(44) 안의 보이는 버튼은 높이 32 다.
      final leave = rect(
        find.descendant(
          of: find.byType(SmallButton),
          matching: find.byType(Container),
        ),
      );
      expect((leave.height, leave.right), (32, 351));
      expect(leave.width, closeTo(66, 1.5));
      expect(leave.center.dy, closeTo(81, 0.6));
      expect(find.byType(AppFooter), findsOneWidget);
      expect(find.byType(BottomNav), findsNothing);
    });

    testWidgets('예시 회원의 값이고 이름만 바꿀 수 있다', (tester) async {
      await _open(tester, _screen);
      const member = SampleMember();
      for (final (label, value, fixed) in [
        ('이메일', member.email, true),
        ('이름', member.name, false),
        ('휴대폰 번호', member.phone, true),
      ]) {
        final box = tester.widget<InputBox>(_field(label));
        expect((box.controller!.text, box.fixed), (value, fixed));
        expect(box.required, !fixed);
      }
      // 아직 누르는 반응만 있다.
      await _press(tester, _button('변경하기'));
      expect(find.byType(EditInfoSampleScreen), findsOneWidget);
    });

    testWidgets('이름을 읽기 전용으로 바꾸면 * 와 [저장하기]가 없다', (tester) async {
      await _open(tester, const EditInfoSampleScreen(canEditName: false));
      final name = tester.widget<InputBox>(_field('이름'));
      expect((name.fixed, name.required), (true, false));
      expect(find.text('저장하기'), findsNothing);
      expect(_text('이름'), findsOneWidget);
    });

    testWidgets('이름이 바뀌고 비어 있지 않을 때만 저장한다', (tester) async {
      await _open(tester, _screen);
      expect(_on(tester, '저장하기'), isFalse);
      for (final (name, on) in [
        ('', false),
        ('   ', false),
        ('홍길동 ', false),
        ('김하늘', true),
      ]) {
        await _type(tester, '이름', name);
        expect(_on(tester, '저장하기'), on, reason: '"$name"');
      }
      await _press(tester, _button('저장하기'));
      expect(_on(tester, '저장하기'), isFalse);
      await _toast(tester, '저장되었습니다.');
      // 저장한 뒤에는 묻지 않고 나간다.
      await _back(tester);
      expect(find.byWidget(_list), findsOneWidget);
    });

    testWidgets('저장하지 않고 나가면 묻는다', (tester) async {
      await _open(tester, _screen);
      await _type(tester, '이름', '김하늘');
      for (final leave in [
        () => _back(tester),
        () async {
          await tester.tap(find.bySemanticsLabel('뒤로가기'));
          await tester.pumpAndSettle();
        },
        () async {
          await tester.dragFrom(const Offset(2, 400), const Offset(250, 0));
          await tester.pumpAndSettle();
        },
      ]) {
        await leave();
        expect(find.byType(LayerPopup), findsOneWidget);
        await tester.tap(_text('계속 입력'));
        await tester.pumpAndSettle();
        expect(find.byType(EditInfoSampleScreen), findsOneWidget);
      }
      await _back(tester);
      await tester.tap(_text('나가기'));
      await tester.pumpAndSettle();
      expect(find.byWidget(_list), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('마이페이지에서 열고, 저장한 이름이 돌아온 카드에 보인다', (tester) async {
      await _open(
        tester,
        const BackScope(
          screen: AppScreen.search,
          child: HomeSampleTabs(tab: SampleTab.myPage),
        ),
      );
      await _press(tester, _text('내정보 수정 / 탈퇴'));
      expect(find.byType(EditInfoSampleScreen), findsOneWidget);
      expect(find.byType(BottomNav), findsNothing);
      await _type(tester, '이름', '김하늘');
      await _press(tester, _button('저장하기'));
      await _toast(tester, '저장되었습니다.');
      await tester.tap(find.bySemanticsLabel('뒤로가기'));
      await tester.pumpAndSettle();
      expect(find.byType(EditInfoSampleScreen), findsNothing);
      expect(_text('김하늘님 반갑습니다'), findsOneWidget);
      // 다시 열면 저장한 이름이고 바로 나갈 수 있다.
      await _press(tester, _text('내정보 수정 / 탈퇴'));
      expect(tester.widget<InputBox>(_field('이름')).controller!.text, '김하늘');
      await _back(tester);
      expect(_text('김하늘님 반갑습니다'), findsOneWidget);
    });

    testWidgets('작은 화면 · 큰 글자 · 긴 값에서도 넘치지 않는다', (tester) async {
      const long = SampleMember(
        name: '아주긴이름을가진회원의이름은줄이바뀌지않고칸안에서움직인다',
        email: 'a.very.long.email.address.for.testing@long-domain.example.com',
      );
      for (final text in [1.0, 2.0, 3.0]) {
        await _open(
          tester,
          const EditInfoSampleScreen(member: long),
          size: const Size(320, 568),
          text: text,
        );
        // 읽기 전용 값은 잘리지 않고 줄이 바뀐다.
        final email = tester.getSize(
          find.descendant(
            of: _field('이메일'),
            matching: find.byType(EditableText),
          ),
        );
        expect(email.height, greaterThan(22 * text * 1.9));
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -9000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.byType(AppFooter)).bottom,
          closeTo(568 - 22, 0.6),
        );
      }
    });
  });

  group('현재 비밀번호 확인', () {
    const label = '현재 비밀번호';

    testWidgets('시안과 자리가 같다', (tester) async {
      await _open(tester, const EditInfoSampleScreen(sheet: InfoSheet.check));
      await _type(tester, label, 'aaaa');
      await _press(tester, _button('비밀번호 재설정'));
      Rect rect(Finder f) => tester.getRect(f).translate(0, 54);
      expect(rect(find.byType(LayerSheet)).top, closeTo(541, 2));
      expect(rect(_field(label)).top, closeTo(698, 1.5));
      expect(rect(_field(label)).height, 52);
      expect(rect(_text('일치하지 않습니다.')).center.dy, closeTo(770, 1.5));
      final cancel = rect(_button('취소'));
      final ok = rect(_button('비밀번호 재설정'));
      expect((cancel.top, cancel.left), (815, 24));
      expect((ok.top, ok.right, ok.left - cancel.right), (815, 351, 8));
      // 지우기와 눈 아이콘은 누르는 칸이 44 이고 겹치지 않는다.
      final clear = tester.getRect(find.byType(ClearButton));
      final eye = tester.getRect(find.bySemanticsLabel('$label 보기'));
      expect((clear.size, eye.size), (const Size(44, 44), const Size(44, 44)));
      expect(clear.right, lessThanOrEqualTo(eye.left));
    });

    testWidgets('틀리면 넘어가지 않고 다시 입력하면 문구가 사라진다', (tester) async {
      await _open(tester, _screen);
      await _press(tester, _button('비밀번호 재설정'));
      expect(_text('비밀번호를 재설정하려면\n현재 사용 중인 비밀번호를 입력해주세요'), findsOneWidget);
      expect(_hidden(tester, label), isTrue);
      expect(find.byType(ClearButton), findsNothing);
      expect(_on(tester, '비밀번호 재설정'), isFalse);

      final height = tester.getSize(find.byType(LayerSheet)).height;
      await _type(tester, label, 'wrong');
      await _press(tester, _button('비밀번호 재설정'));
      expect(_note(tester, '일치하지 않습니다.')!.error, isTrue);
      expect(find.text('현재 비밀번호 확인'), findsOneWidget);
      await _type(tester, label, 'wrong1');
      expect(_note(tester, '일치하지 않습니다.'), isNull);
      expect(tester.getSize(find.byType(LayerSheet)).height, height);

      await tester.tap(find.bySemanticsLabel('$label 보기'));
      await tester.pumpAndSettle();
      expect(_hidden(tester, label), isFalse);
      await tester.tap(find.byType(ClearButton));
      await tester.pumpAndSettle();
      expect(_on(tester, '비밀번호 재설정'), isFalse);
      expect(find.byType(ClearButton), findsNothing);
      // 비운 뒤에는 묻지 않고 닫힌다.
      await _back(tester);
      expect(find.byType(LayerSheet), findsNothing);
      expect(find.byType(EditInfoSampleScreen), findsOneWidget);
    });

    testWidgets('맞으면 닫히고 재설정 시트가 이어서 열린다', (tester) async {
      await _open(tester, _screen);
      await _press(tester, _button('비밀번호 재설정'));
      await _type(tester, label, samplePassword);
      await _press(tester, _button('비밀번호 재설정'));
      expect(find.byType(LayerSheet), findsOneWidget);
      expect(_field(label), findsNothing);
      expect(_field('비밀번호 확인'), findsOneWidget);
      // 뒤로가기는 앞 시트가 아니라 화면이다.
      await _back(tester);
      expect(find.byType(LayerSheet), findsNothing);
      expect(find.byType(EditInfoSampleScreen), findsOneWidget);
    });

    testWidgets('입력 중 뒤로가기와 바깥 누르기는 묻고 [취소]는 바로 닫는다', (tester) async {
      await _open(tester, _screen);
      await _press(tester, _button('비밀번호 재설정'));
      await _type(tester, label, 'abc');
      for (final leave in [
        () => _back(tester),
        () async {
          await tester.tapAt(const Offset(180, 20));
          await tester.pumpAndSettle();
        },
      ]) {
        await leave();
        expect(find.byType(LayerPopup), findsOneWidget);
        await tester.tap(_text('계속 입력'));
        await tester.pumpAndSettle();
        expect(find.byType(LayerSheet), findsOneWidget);
      }
      await _press(tester, _button('취소'));
      expect(find.byType(LayerPopup), findsNothing);
      expect(find.byType(LayerSheet), findsNothing);
    });
  });

  group('비밀번호 재설정', () {
    const reset = EditInfoSampleScreen(sheet: InfoSheet.reset);

    testWidgets('시안과 자리가 같다', (tester) async {
      await _open(tester, reset);
      Rect rect(Finder f) => tester.getRect(f).translate(0, 54);
      // 칸의 자리에는 위의 이름(21)과 사이(8)가 들어 있다.
      expect(rect(find.byType(LayerSheet)).top, closeTo(449, 3));
      expect(rect(_field('비밀번호')).top, closeTo(568 - 29, 1));
      expect(rect(_field('비밀번호 확인')).top, closeTo(699 - 29, 2));
      expect(rect(_button('저장')).top, 815);
    });

    testWidgets('규칙과 일치를 확인하고 둘 다 맞을 때만 저장한다', (tester) async {
      await _open(tester, reset);
      // 처음에는 안내가 붉지 않고 비교 문구가 없다.
      expect(_note(tester, passwordGuide)!.error, isFalse);
      expect(_note(tester, '일치하지 않습니다.'), isNull);
      expect(_note(tester, passwordSame), isNull);
      expect(_on(tester, '저장'), isFalse);

      for (final (password, confirm, bad, same, on) in [
        ('abc', '', true, null, false),
        ('abcdefg1', '', true, null, false),
        ('abcdef1!', '', false, null, false),
        ('abcdef1!', 'abcdef1', false, false, false),
        ('abcdef1!', 'abcdef1!', false, true, true),
        ('abc', 'abc', true, true, false),
        ('Abcdefghij12345678!@#', 'Abcdefghij12345678!@#', true, true, false),
        ('Abcdefghij1234567!@#', 'Abcdefghij1234567!@#', false, true, true),
        ('Abcdefghij1234567!@#', 'abcdef1!', false, false, false),
      ]) {
        final reason = '$password / $confirm';
        await _type(tester, '비밀번호', password);
        await _type(tester, '비밀번호 확인', confirm);
        expect(_note(tester, passwordGuide)!.error, bad, reason: reason);
        expect(
          tester.widget<InputBox>(_field('비밀번호')).error,
          bad ? passwordGuide : null,
        );
        expect(
          _note(tester, passwordSame)?.success,
          (same ?? false) ? true : null,
          reason: reason,
        );
        expect(
          _note(tester, '일치하지 않습니다.')?.error,
          same == false ? true : null,
          reason: reason,
        );
        expect(_on(tester, '저장'), on, reason: reason);
      }
    });

    testWidgets('[저장]하면 닫히고 안내가 보인다', (tester) async {
      await _open(tester, reset);
      await _type(tester, '비밀번호', 'abcdef1!');
      await _type(tester, '비밀번호 확인', 'abcdef1!');
      await _press(tester, _button('저장'));
      expect(find.byType(LayerSheet), findsNothing);
      expect(find.byType(EditInfoSampleScreen), findsOneWidget);
      await _toast(tester, '비밀번호가 재설정되었습니다.');
    });

    testWidgets('두 칸은 따로 지우고 따로 보인다', (tester) async {
      await _open(tester, reset);
      await _type(tester, '비밀번호', 'abcdef1!');
      await _type(tester, '비밀번호 확인', 'abcdef1!');
      await tester.tap(find.bySemanticsLabel('비밀번호 확인 보기'));
      await tester.pumpAndSettle();
      expect(
        (_hidden(tester, '비밀번호'), _hidden(tester, '비밀번호 확인')),
        (true, false),
      );
      await tester.tap(find.bySemanticsLabel('비밀번호 확인 지우기'));
      await tester.pumpAndSettle();
      expect(_note(tester, passwordSame), isNull);
      expect(_on(tester, '저장'), isFalse);
      expect(
        tester.widget<InputBox>(_field('비밀번호')).controller!.text,
        'abcdef1!',
      );
    });

    testWidgets('비밀번호 찾기와 문구가 같다', (tester) async {
      await _open(tester, const FindAccountSampleScreen(tab: FindTab.password));
      expect(tester.widget<InputBox>(_field('새 비밀번호')).hint, passwordGuide);
      expect(tester.widget<InputBox>(_field('비밀번호 확인')).hint, passwordAgain);
    });
  });

  testWidgets('키보드가 올라와도 입력칸과 버튼이 보인다', (tester) async {
    for (final (sheet, labels, ok) in [
      (InfoSheet.check, ['현재 비밀번호'], '비밀번호 재설정'),
      (InfoSheet.reset, ['비밀번호', '비밀번호 확인'], '저장'),
    ]) {
      for (final (size, keyboard) in [
        (const Size(375, 812), 336.0),
        (const Size(402, 874), 336.0),
        (const Size(320, 568), 253.0),
      ]) {
        await _open(tester, EditInfoSampleScreen(sheet: sheet), size: size);
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();
        for (final label in labels) {
          await tester.showKeyboard(
            find.descendant(
              of: _field(label),
              matching: find.byType(TextField),
            ),
          );
          await tester.pumpAndSettle();
          final scroll = tester.getRect(
            find.descendant(
              of: find.byType(LayerSheet),
              matching: find.byType(SingleChildScrollView),
            ),
          );
          final box = tester.getRect(_field(label));
          expect(box.top, greaterThanOrEqualTo(scroll.top), reason: '$size');
          expect(box.bottom, lessThanOrEqualTo(scroll.bottom + 0.1));
          expect(
            tester.getRect(_button(ok)).bottom,
            lessThanOrEqualTo(size.height - keyboard),
          );
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('작은 화면에서 글자를 키우고 키보드를 올려도 시트가 넘치지 않고 끝까지 스크롤된다', (tester) async {
    for (final sheet in InfoSheet.values) {
      for (final text in [1.5, 2.0, 3.0]) {
        for (final keyboard in [0.0, 253.0]) {
          await _open(
            tester,
            EditInfoSampleScreen(sheet: sheet),
            size: const Size(320, 568),
            text: text,
          );
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$sheet, 글자 $text, 키보드 $keyboard',
          );
          await tester.drag(
            find
                .descendant(
                  of: find.byType(LayerSheet),
                  matching: find.byType(SingleChildScrollView),
                )
                .first,
            const Offset(0, -9000),
          );
          await tester.pumpAndSettle();
          expect(
            tester.getRect(_button('취소')).bottom,
            lessThanOrEqualTo(568 - keyboard),
          );
        }
      }
    }
  });
}
