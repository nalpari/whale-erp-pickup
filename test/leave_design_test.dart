import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/sample_member.dart';
import 'package:pickup/design/screens/edit_info_screen.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/design/screens/leave_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/bottom_nav.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/choice_box.dart';
import 'package:pickup/widgets/input_box.dart';
import 'package:pickup/widgets/input_text.dart';
import 'package:pickup/widgets/layer_popup.dart';
import 'package:pickup/widgets/select_options.dart';

const _list = Text('목록');
const _missing = '탈퇴 유의사항 확인을 선택하지 않았습니다.';
const _done = '회원탈퇴가 완료되었습니다.';
const _blocked = '진행 중인 주문이나 환불이 있어 탈퇴할 수 없습니다.';

/// 가이드처럼 목록 위에 [screen] 을 연다.
Future<void> _open(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(375, 900),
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

final _leave = find.byWidgetPredicate(
  (w) => w is AppButton && w.text == '회원탈퇴 및 데이터 삭제하기',
);

Future<void> _press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

bool _noted(WidgetTester tester) =>
    tester.widget<InputNote>(find.byType(InputNote)).visible;

void main() {
  test('이름은 가운데를 가린다', () {
    for (final (name, masked) in [
      ('', ''),
      ('김', '김'),
      ('김솔', '김*'),
      ('홍길동', '홍*동'),
      ('남궁하늘', '남**늘'),
    ]) {
      expect(SampleMember(name: name).maskedName, masked);
    }
  });

  testWidgets('시안과 자리가 같다', (tester) async {
    await _open(tester, const LeaveSampleScreen());
    // 시안의 자리에서 가짜 상태바 54 를 뺀다.
    Rect rect(Finder f) => tester.getRect(f).translate(0, 54);
    for (final (i, top) in [320.0, 382.0, 444.0, 506.0].indexed) {
      final row = rect(find.byType(ChoiceRow).at(i));
      expect(row.top, closeTo(top, 1.5));
      expect((row.left, row.right, row.height), (22, 353, 52));
    }
    final input = rect(find.byType(InputBox));
    expect(input.top, closeTo(607, 1.5));
    expect(input.height, 80);
    // 글은 칸의 위에서 시작한다.
    expect(
      tester.getRect(find.byType(EditableText)).top + 54 - input.top,
      closeTo(14, 1),
    );
    expect(rect(find.byType(CheckOption)).center.dy, closeTo(797.5, 2));
    expect(rect(_leave).top, closeTo(844, 2));
    expect(rect(_leave).height, 52);
    expect(_text('홍*동님,\n탈퇴 이유를 알려주세요.'), findsOneWidget);
    expect(find.byType(BottomNav), findsNothing);
  });

  testWidgets('이유는 여러 개 선택하고 다시 누르면 풀린다', (tester) async {
    await _open(tester, const LeaveSampleScreen());
    List<bool> values() => tester
        .widgetList<ChoiceRow>(find.byType(ChoiceRow))
        .map((r) => r.value)
        .toList();
    await _press(tester, find.byType(ChoiceRow).at(0));
    await _press(tester, find.byType(ChoiceRow).at(2));
    expect(values(), [true, false, true, false]);
    expect(
      tester.getSemantics(find.byType(ChoiceRow).at(0)),
      isSemantics(
        label: '이용할 수 있는 점포 부족',
        isChecked: true,
        isButton: true,
        hasTapAction: true,
      ),
    );
    await _press(tester, find.byType(ChoiceRow).at(0));
    expect(values(), [false, false, true, false]);
  });

  testWidgets('직접 입력은 200자까지이고 글자 수를 보인다', (tester) async {
    await _open(tester, const LeaveSampleScreen());
    expect(_text('직접 입력 (0 / 200)'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '가나다\n라');
    await tester.pump();
    expect(_text('직접 입력 (5 / 200)'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '가' * 230);
    await tester.pumpAndSettle();
    expect(_text('직접 입력 (200 / 200)'), findsOneWidget);
    expect(tester.getSize(find.byType(InputBox)).height, 80);
  });

  testWidgets('유의사항 확인이 없으면 남고, 이유 없이도 탈퇴해 홈으로 간다', (tester) async {
    await _open(tester, const LeaveSampleScreen());
    expect(_noted(tester), isFalse);
    final top = tester.getRect(_leave).top;
    await _press(tester, _leave);
    expect(_noted(tester), isTrue);
    expect(_text(_missing), findsOneWidget);
    expect(tester.getRect(_leave).top, top);
    expect(find.byType(LayerPopup), findsNothing);

    await _press(tester, find.byType(CheckOption));
    expect(_noted(tester), isFalse);
    await _press(tester, _leave);
    expect(_text(_done), findsOneWidget);
    expect(_text('취소'), findsNothing);
    await _press(tester, _text('확인'));
    expect(find.byType(LeaveSampleScreen), findsNothing);
    expect(find.byType(HomeSampleTabs), findsOneWidget);
  });

  testWidgets('완료 안내를 뒤로가기로 닫아도 홈으로 간다', (tester) async {
    await _open(tester, const LeaveSampleScreen());
    await _press(tester, find.byType(CheckOption));
    await _press(tester, _leave);
    await _back(tester);
    expect(find.byType(LeaveSampleScreen), findsNothing);
    expect(find.byType(HomeSampleTabs), findsOneWidget);
  });

  testWidgets('진행 중인 주문이 있으면 탈퇴하지 않고 입력이 유지된다', (tester) async {
    await _open(tester, const LeaveSampleScreen(blocked: true));
    await _press(tester, find.byType(ChoiceRow).first);
    // 유의사항 확인을 먼저 본다.
    await _press(tester, _leave);
    expect(_noted(tester), isTrue);
    await _press(tester, find.byType(CheckOption));
    await _press(tester, _leave);
    expect(_text(_blocked), findsOneWidget);
    await _press(tester, _text('확인'));
    expect(find.byType(LeaveSampleScreen), findsOneWidget);
    expect(
      tester.widget<ChoiceRow>(find.byType(ChoiceRow).first).value,
      isTrue,
    );
  });

  testWidgets('선택하거나 입력한 것이 있을 때만 나가기 전에 묻는다', (tester) async {
    await _open(tester, const LeaveSampleScreen());
    await _back(tester);
    expect(find.byWidget(_list), findsOneWidget);
    for (final change in [
      () => _press(tester, find.byType(ChoiceRow).first),
      () => _press(tester, find.byType(CheckOption)),
      () async {
        await tester.enterText(find.byType(TextField), '의견');
        await tester.pumpAndSettle();
      },
    ]) {
      await _open(tester, const LeaveSampleScreen());
      await change();
      await _back(tester);
      expect(find.byType(LayerPopup), findsOneWidget);
      await _press(tester, _text('계속 입력'));
      expect(find.byType(LeaveSampleScreen), findsOneWidget);
      await _back(tester);
      await _press(tester, _text('나가기'));
      expect(find.byWidget(_list), findsOneWidget);
    }
  });

  testWidgets('내정보 수정의 [회원탈퇴]로 열고, 저장한 이름을 가려서 보인다', (tester) async {
    await _open(tester, const EditInfoSampleScreen());
    await tester.enterText(find.byType(TextField).at(1), '김하늘');
    await tester.pumpAndSettle();
    await _press(tester, _text('저장하기'));
    await tester.pump(const Duration(seconds: 3));
    await _press(tester, _text('회원탈퇴'));
    expect(_text('김*늘님,\n탈퇴 이유를 알려주세요.'), findsOneWidget);
    await _back(tester);
    expect(find.byType(EditInfoSampleScreen), findsOneWidget);
  });

  testWidgets('키보드가 올라와도 직접 입력 칸이 보인다', (tester) async {
    for (final (size, keyboard) in [
      (const Size(375, 812), 336.0),
      (const Size(320, 568), 253.0),
    ]) {
      await _open(tester, const LeaveSampleScreen(), size: size);
      await tester.ensureVisible(find.byType(InputBox));
      await tester.showKeyboard(find.byType(TextField));
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(InputBox)).bottom,
        lessThanOrEqualTo(size.height - keyboard),
      );
    }
  });

  testWidgets('작은 화면 · 큰 글자 · 긴 이름에서도 넘치지 않는다', (tester) async {
    for (final text in [1.0, 2.0, 3.0]) {
      await _open(
        tester,
        const LeaveSampleScreen(
          member: SampleMember(name: '아주긴이름을가진회원의이름은줄이바뀐다'),
        ),
        size: const Size(320, 568),
        text: text,
      );
      await _press(tester, _leave);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(_leave).bottom, lessThanOrEqualTo(568));
    }
  });
}
