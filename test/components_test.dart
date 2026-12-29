import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/design_app.dart';
import 'package:pickup/design/screens/components.dart';
import 'package:pickup/widgets/app_footer.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/bottom_nav.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/count_stepper.dart';
import 'package:pickup/widgets/empty_view.dart';
import 'package:pickup/widgets/input_box.dart';
import 'package:pickup/widgets/input_text.dart';
import 'package:pickup/widgets/layer_popup.dart';
import 'package:pickup/widgets/motion.dart';
import 'package:pickup/widgets/product_tiles.dart';
import 'package:pickup/widgets/segment_tab.dart';
import 'package:pickup/widgets/select_options.dart';
import 'package:pickup/widgets/top_nav.dart';

Future<void> _show(
  WidgetTester tester,
  Widget child, {
  bool still = false,
  double text = 1,
  Size size = const Size(375, 4000),
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      theme: buildAppTheme(),
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: still,
          textScaler: TextScaler.linear(text),
        ),
        child: app!,
      ),
      home: child,
    ),
  );
  await tester.pumpAndSettle();
}

/// 컴포넌트 화면의 본문 스크롤. 앞의 것은 묶음 이름 줄이고, 뒤에는 팝업 안의 스크롤이 있다.
final _page = find.byType(SingleChildScrollView).at(1);

Widget _center(Widget child) => Material(child: Center(child: child));

/// 값이 바뀌면 다시 그리는 틀.
Widget _state<T>(T start, Widget Function(T, ValueChanged<T>) build) {
  var value = start;
  return _center(
    StatefulBuilder(
      builder: (_, set) => build(value, (v) => set(() => value = v)),
    ),
  );
}

double _scale(WidgetTester tester, Finder of) => tester
    .widget<ScaleTransition>(
      find.descendant(of: of, matching: find.byType(ScaleTransition)).first,
    )
    .scale
    .value;

void main() {
  test('애니메이션은 모두 300ms 미만이다', () {
    for (final d in [
      AppMotion.press,
      AppMotion.check,
      AppMotion.toggle,
      AppMotion.tab,
      AppMotion.menu,
      AppMotion.number,
      AppMotion.field,
      AppMotion.popup,
      AppMotion.sheet,
      AppMotion.toast,
      AppMotion.toastOut,
      AppMotion.badge * 2,
    ]) {
      expect(d, lessThan(const Duration(milliseconds: 300)));
    }
  });

  testWidgets('가이드 목록에서 컴포넌트를 열고 돌아온다', (tester) async {
    // 목록이 모두 보이는 높이.
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(375, 2700);
    addTearDown(tester.view.reset);
    runApp(const DesignApp());
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<ListTile>(find.byType(ListTile))
          .map((e) => (e.title! as Text).data),
      [
        '디자인 가이드',
        '스플래시',
        '컴포넌트',
        '로그인',
        '회원가입',
        '회원가입 완료',
        '아이디 찾기',
        '비밀번호 찾기',
        '홈',
        '위치 설정(주소 없음)',
        '위치 설정(주소 있음)',
        '정렬 방식',
        '주소검색',
        '검색하기',
        '즐겨찾기',
        '매장',
        '매장(준비중)',
        '매장정보',
        '메뉴상세',
        '장바구니',
        '지도',
        '옵션변경',
        '요청사항',
        '요청사항 직접 입력',
        '장바구니(비었을 때)',
        '결제 실패',
        '결제 실패(주문 취소만)',
        '주문 완료',
        '주문내역',
        '주문내역(비었을 때)',
        '주문상세',
        '전자영수증',
        '마이페이지',
        '내정보 수정',
        '현재 비밀번호 확인',
        '비밀번호 재설정',
        '회원탈퇴',
        '회원탈퇴(진행 중인 주문)',
        '환경설정',
        '이용약관',
      ],
    );
    await tester.tap(find.text('컴포넌트'));
    await tester.pumpAndSettle();
    expect(find.byType(ComponentsPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ComponentsPage), findsNothing);
    expect(find.text('화면 목록'), findsOneWidget);
  });

  testWidgets('모든 컴포넌트가 한 화면에 있다', (tester) async {
    await _show(tester, const ComponentsPage());
    for (final (type, count) in [
      (InputBox, 8),
      (AppButton, 14), // 팝업의 버튼 넷과 [팝업 열기], 바텀시트의 버튼 하나.
      (LayerPopup, 3),
      (EmptyView, 4),
      (CheckOption, 2),
      (ToggleOption, 2),
      (RadioOption<int>, 2),
      (SegmentTab, 1),
      (TopNav, 5), // 화면의 머리줄이 하나 더 있다.
      (BottomNav, 1),
      (CountStepper, 2), // 주문 카드 안에 하나 더 있다.
      (AppFooter, 1),
      (ReorderTile, 1),
      (StoreTile, 2),
      (SearchTile, 1),
      (PriceTile, 3),
      (OrderTile, 1),
    ]) {
      expect(find.byType(type), findsNWidgets(count), reason: '$type');
    }
  });

  testWidgets('위의 묶음 이름은 고정되고 누르면 그 위치로 옮긴다', (tester) async {
    for (final still in [false, true]) {
      await _show(
        tester,
        const ComponentsPage(),
        still: still,
        size: const Size(375, 812),
      );
      // 첫 글자는 위의 묶음 이름, 둘째는 본문 제목이다.
      final bar = tester.getRect(find.text('버튼').first);
      final top = tester.getRect(_page).top;
      for (final name in [
        '결과 없음',
        '바텀시트',
        '팝업',
        '카드',
        '버튼',
        '뱃지',
        '탭과 이동',
        '선택',
        '입력',
      ]) {
        await tester.ensureVisible(find.text(name).first);
        await tester.pump();
        await tester.tap(find.text(name).first);
        await tester.pump();
        if (still) {
          await tester.pump(const Duration(milliseconds: 1));
        } else {
          await tester.pumpAndSettle();
        }
        expect(
          tester.getRect(find.text(name).last).top,
          closeTo(top + 32, 1),
          reason: '$name, 동작 줄이기 $still',
        );
        // 묶음 이름 줄은 옆으로만 움직인다.
        expect(tester.getRect(find.text('버튼').first).top, bar.top);
      }
    }
  });

  testWidgets('묶음 이름을 연달아 눌러도 마지막 위치에 멈춘다', (tester) async {
    await _show(tester, const ComponentsPage(), size: const Size(375, 812));
    final top = tester.getRect(_page).top;
    for (final name in ['카드', '입력', '선택', '카드', '버튼']) {
      await tester.tap(find.text(name).first);
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('버튼').last).top, closeTo(top + 32, 1));
  });

  testWidgets('키보드가 올라와도 입력칸이 가려지지 않는다', (tester) async {
    for (final i in [0, 1, 2, 3, 5]) {
      tester.view.viewInsets = FakeViewPadding.zero;
      await _show(tester, const ComponentsPage(), size: const Size(375, 667));
      final box = find.byType(InputBox).at(i);
      // 마지막 칸은 그대로면 키보드(위쪽 끝 367)에 가려지는 자리다.
      if (i >= 3) expect(tester.getRect(box).bottom, greaterThan(367));
      await tester.showKeyboard(
        find.descendant(of: box, matching: find.byType(EditableText)),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(box).bottom, lessThanOrEqualTo(367), reason: '$i');
    }
  });

  testWidgets('좁은 폰에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    await _show(
      tester,
      const ComponentsPage(),
      text: 2,
      size: const Size(320, 7000),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('긴 점포명 · 메뉴 이름에서 넘치지 않는다', (tester) async {
    const long = '세상에서가장이름이긴커피생활서울특별시중구무교동본점플래그십스토어';
    const photo = SizedBox();
    await _show(
      tester,
      Material(
        child: ListView(
          children: [
            ReorderTile(
              photo: photo,
              name: long,
              summary: long,
              onReorder: () {},
            ),
            const StoreTile(
              photo: photo,
              name: long,
              menus: long,
              favorites: 1234567,
              orders: 1234567,
              distance: long,
            ),
            const SearchTile(
              photo: photo,
              name: TextSpan(text: long),
              address: long,
            ),
            const PriceTile(
              photo: photo,
              name: long,
              description: long,
              price: 123456789,
              originalPrice: 123456789,
            ),
            OrderTile(
              name: long,
              price: 123456789,
              originalPrice: 123456789,
              options: const [(long, '+123,456,789원')],
              total: 123456789,
              count: 99,
              onMinus: () {},
              onPlus: () {},
              onChangeOption: () {},
              onDelete: () {},
              onAddMenu: () {},
            ),
            TopNav(title: long, onBack: () {}, cartCount: 1000, onCart: () {}),
          ],
        ),
      ),
      size: const Size(320, 1600),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('누르는 칸은 모두 44 이상이고 이름이 있다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, const ComponentsPage());
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('글자색이 바뀌는 글자도 Pretendard 다', (tester) async {
    await _show(tester, const ComponentsPage());
    for (final text in ['비밀번호 찾기', '주문내역', '프랜차이즈']) {
      final p = tester.renderObject<RenderParagraph>(
        find
            .descendant(of: find.text(text), matching: find.byType(RichText))
            .first,
      );
      expect(p.text.style?.fontFamily, AppText.family, reason: text);
    }
  });

  testWidgets('버튼은 누르는 동안 작아지고 떼면 돌아온다', (tester) async {
    var taps = 0;
    await _show(
      tester,
      _center(AppButton.look('확인', ButtonLook.dark, onTap: () => taps++)),
    );
    final button = find.byType(AppButton);
    final press = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(_scale(tester, button), inExclusiveRange(0.97, 1));
    await tester.pump(AppMotion.press);
    expect(_scale(tester, button), 0.97);
    await press.up();
    await tester.pumpAndSettle();
    expect(_scale(tester, button), 1);
    expect(taps, 1);
  });

  testWidgets('꺼진 버튼은 눌러도 작아지지 않는다', (tester) async {
    await _show(tester, _center(AppButton.look('확인', ButtonLook.dark)));
    final button = find.byType(AppButton);
    final press = await tester.startGesture(tester.getCenter(button));
    await tester.pumpAndSettle();
    expect(_scale(tester, button), 1);
    await press.up();
  });

  testWidgets('기존 버튼과 수량은 새 효과를 쓰지 않는다', (tester) async {
    await _show(
      tester,
      _center(
        Column(
          children: [
            AppButton('확인', onTap: () {}),
            AppButton.outline('취소', onTap: () {}),
            CountStepper(count: 1, onMinus: null, onPlus: () {}),
          ],
        ),
      ),
    );
    expect(find.byType(PressScale), findsNothing);
  });

  testWidgets('카드 안의 버튼을 누르면 카드는 작아지지 않는다', (tester) async {
    var card = 0, reorder = 0;
    await _show(
      tester,
      _center(
        ReorderTile(
          photo: const SizedBox(),
          name: '점포',
          summary: '메뉴',
          onReorder: () => reorder++,
          onTap: () => card++,
        ),
      ),
    );
    final tile = find.byType(ReorderTile);
    var press = await tester.startGesture(tester.getCenter(find.text('재주문')));
    await tester.pumpAndSettle();
    expect(_scale(tester, tile), 1);
    await press.up();
    expect((card, reorder), (0, 1));

    press = await tester.startGesture(tester.getCenter(find.text('점포')));
    await tester.pumpAndSettle();
    expect(_scale(tester, tile), 0.97);
    // 목록을 밀면 바로 돌아온다.
    await press.moveBy(const Offset(0, 40));
    await tester.pumpAndSettle();
    expect(_scale(tester, tile), 1);
    await press.up();
    expect((card, reorder), (0, 1));
  });

  testWidgets('체크박스 · 토글 · 라디오: 상태와 화면 낭독기 값', (tester) async {
    final handle = tester.ensureSemantics();
    SemanticsNode node(String label) =>
        tester.getSemantics(find.bySemanticsLabel(label));

    await _show(
      tester,
      _state(false, (v, set) => CheckOption('동의', value: v, onChanged: set)),
    );
    expect(
      node('동의'),
      isSemantics(hasCheckedState: true, isChecked: false, hasTapAction: true),
    );
    await tester.tap(find.text('동의'));
    await tester.pumpAndSettle();
    expect(node('동의'), isSemantics(hasCheckedState: true, isChecked: true));

    await _show(
      tester,
      _state(false, (v, set) => ToggleOption('알림', value: v, onChanged: set)),
    );
    await tester.tap(find.text('알림'));
    await tester.pumpAndSettle();
    expect(node('알림'), isSemantics(hasToggledState: true, isToggled: true));

    await _show(
      tester,
      _state(
        0,
        (v, set) => Column(
          children: [
            for (final i in [0, 1])
              RadioOption('$i번', value: i, groupValue: v, onChanged: set),
          ],
        ),
      ),
    );
    await tester.tap(find.text('1번'));
    await tester.pumpAndSettle();
    expect(node('0번'), isSemantics(isChecked: false));
    expect(
      node('1번'),
      isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
    );
    handle.dispose();
  });

  testWidgets('토글 손잡이는 연달아 눌러도 지금 자리에서 이어서 움직인다', (tester) async {
    await _show(
      tester,
      _state(false, (v, set) => ToggleOption('알림', value: v, onChanged: set)),
    );
    double knob() => tester
        .getTopLeft(
          find.descendant(
            of: find.byType(AnimatedAlign),
            matching: find.byType(DecoratedBox),
          ),
        )
        .dx;
    final off = knob();
    await tester.tap(find.text('알림'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final mid = knob();
    expect(mid, inExclusiveRange(off, off + 20));
    await tester.tap(find.text('알림'));
    await tester.pump();
    expect(knob(), closeTo(mid, 0.01));
    await tester.pumpAndSettle();
    expect(knob(), off);
  });

  testWidgets('탭: 바탕이 미끄러지고 빠르게 눌러도 마지막 탭에 멈춘다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(
      tester,
      _state(
        0,
        (v, set) =>
            SegmentTab(labels: const ['가', '나', '다'], index: v, onChanged: set),
      ),
    );
    double left() => tester
        .getTopLeft(
          find.descendant(
            of: find.byType(AnimatedPositioned),
            matching: find.byType(DecoratedBox),
          ),
        )
        .dx;
    final start = left();
    for (final t in ['나', '다', '가', '다']) {
      final before = left();
      await tester.tap(find.text(t));
      await tester.pump();
      expect(left(), closeTo(before, 0.01));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await tester.pumpAndSettle();
    expect(left() - start, 2 * (((375 - 6 - 12) / 3).floor() + 6));
    expect(
      tester.getSemantics(find.bySemanticsLabel('다')),
      isSemantics(isSelected: true, isButton: true),
    );
    handle.dispose();
  });

  testWidgets('하단 메뉴: 누른 칸이 선택된다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(
      tester,
      _state(
        0,
        (v, set) => BottomNav(
          items: const [
            (icon: 'nav_home', label: '홈'),
            (icon: 'nav_my', label: '마이페이지'),
          ],
          index: v,
          onChanged: set,
        ),
      ),
    );
    await tester.tap(find.text('마이페이지'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('마이페이지')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('홈')),
      isSemantics(hasSelectedState: true, isSelected: false),
    );
    handle.dispose();
  });

  testWidgets('수량: 연달아 눌러도 모두 반영하고 마지막 숫자만 보인다', (tester) async {
    await _show(
      tester,
      _state(
        1,
        (v, set) => CountStepper.filled(
          count: v,
          onMinus: v > 1 ? () => set(v - 1) : null,
          onPlus: () => set(v + 1),
        ),
      ),
    );
    final plus = find.bySemanticsLabel('수량 더하기');
    final minus = find.bySemanticsLabel('수량 빼기');
    await tester.tap(plus);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    // 늘 때는 새 숫자가 아래에서 올라온다.
    expect(
      tester.getCenter(find.text('2')).dy,
      greaterThan(tester.getCenter(find.text('1')).dy),
    );
    for (var i = 0; i < 9; i++) {
      await tester.tap(plus);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(find.text('11'), findsOneWidget);
    for (var i = 0; i < 15; i++) {
      await tester.tap(minus);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsNothing);
  });

  testWidgets('장바구니 숫자는 바뀔 때 커졌다 돌아오고 0이면 숨긴다', (tester) async {
    await _show(
      tester,
      _state(
        1,
        (v, set) => TopNav(
          title: '점포',
          cartCount: v,
          onCart: () => set(v == 3 ? 0 : v + 1),
        ),
      ),
    );
    final cart = find.bySemanticsLabel(RegExp('^장바구니, '));
    double size() => tester
        .widget<ScaleTransition>(
          find
              .ancestor(
                of: find.byType(Text).last,
                matching: find.byType(ScaleTransition),
              )
              .first,
        )
        .scale
        .value;
    await tester.tap(cart);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(size(), greaterThan(1));
    // 커지는 중에 또 눌러도 멈춘 채로 있지 않는다.
    await tester.tap(cart);
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    expect(size(), 1);
    await tester.tap(cart);
    await tester.pumpAndSettle();
    expect(find.text('0'), findsNothing);
    expect(find.bySemanticsLabel('장바구니'), findsOneWidget);
  });

  testWidgets('입력칸: 눈 아이콘으로 보이기 · 숨기기, 포커스 테두리', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, _center(const InputBox(label: '비밀번호', password: true)));
    bool hidden() =>
        tester.widget<EditableText>(find.byType(EditableText)).obscureText;
    Color border() =>
        ((tester
                            .widget<DecoratedBox>(
                              find
                                  .descendant(
                                    of: find.byType(InputBox),
                                    matching: find.byType(DecoratedBox),
                                  )
                                  .first,
                            )
                            .decoration
                        as BoxDecoration)
                    .border!
                as Border)
            .top
            .color;
    expect(find.bySemanticsLabel('비밀번호'), findsOneWidget);
    expect(border(), AppColors.soft);
    await tester.enterText(find.byType(TextField), 'whale');
    await tester.pumpAndSettle();
    expect(border(), AppColors.primary);
    expect(hidden(), isTrue);
    await tester.tap(find.bySemanticsLabel('비밀번호 보기'));
    await tester.pumpAndSettle();
    expect(hidden(), isFalse);
    expect(find.text('whale'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('비밀번호 숨기기'));
    await tester.pumpAndSettle();
    expect(hidden(), isTrue);
    handle.dispose();
  });

  testWidgets('입력칸: 오류 테두리와 남은 시간, 고치면 오류가 사라진다', (tester) async {
    final handle = tester.ensureSemantics();
    const message = '인증번호가 맞지 않아요.';
    final code = TextEditingController(text: '1234');
    addTearDown(code.dispose);
    var wrong = true;
    await _show(
      tester,
      StatefulBuilder(
        builder: (context, setState) => _center(
          Column(
            children: [
              InputBox(
                label: '인증번호',
                showLabel: true,
                required: true,
                error: wrong ? message : null,
                timeLeft: const Duration(minutes: 2, seconds: 5),
                controller: code,
                onChanged: (_) => setState(() => wrong = false),
              ),
              InputNote(message, error: true, visible: wrong),
            ],
          ),
        ),
      ),
    );
    Color edge() =>
        ((tester
                            .widget<AnimatedContainer>(
                              find.descendant(
                                of: find.byType(InputBox),
                                matching: find.byType(AnimatedContainer),
                              ),
                            )
                            .decoration!
                        as BoxDecoration)
                    .border!
                as Border)
            .top
            .color;
    double note() => tester
        .widget<AnimatedOpacity>(
          find.descendant(
            of: find.byType(InputNote),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;
    expect(find.text('2:05'), findsOneWidget);
    expect(find.bySemanticsLabel('남은 시간 2분 5초'), findsOneWidget);
    expect(find.bySemanticsLabel('인증번호, 필수, 오류, $message'), findsOneWidget);
    expect(edge(), AppColors.alert);
    expect(note(), 1);
    await tester.enterText(find.byType(TextField), '123');
    await tester.pumpAndSettle();
    expect(edge(), AppColors.primary);
    expect(note(), 0);
    expect(find.bySemanticsLabel('인증번호, 필수'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('꺼진 입력칸은 입력할 수 없고 눈 아이콘도 눌리지 않는다', (tester) async {
    await _show(
      tester,
      _center(const InputBox(label: '비밀번호', password: true, enabled: false)),
    );
    await tester.tap(find.byType(TextField), warnIfMissed: false);
    await tester.tap(find.bySemanticsLabel('비밀번호 보기'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).obscureText,
      isTrue,
    );
  });

  testWidgets('읽기 전용 입력칸은 값을 바꿀 수 없다', (tester) async {
    await _show(
      tester,
      _center(
        InputBox(
          label: '이메일',
          readOnly: true,
          controller: TextEditingController(text: 'a@b.c'),
        ),
      ),
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).readOnly,
      isTrue,
    );
  });

  testWidgets('동작 줄이기: 이동과 크기 변화가 없고 색은 바뀐다', (tester) async {
    await _show(tester, const ComponentsPage(), still: true);
    final stepper = find.byType(CountStepper).first;
    final tab = find.descendant(
      of: find.byType(AnimatedPositioned),
      matching: find.byType(DecoratedBox),
    );
    final start = tester.getTopLeft(tab).dx;
    await tester.tap(find.text('비밀번호 찾기'));
    await tester.tap(find.bySemanticsLabel('수량 더하기').first);
    await tester.tap(find.bySemanticsLabel(RegExp('^장바구니, ')).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    // 중간 자리 없이 바로 옮긴다.
    final moved = tester.getTopLeft(tab).dx;
    expect(moved, greaterThan(start + 100));
    expect(
      find.descendant(of: stepper, matching: find.text('2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stepper, matching: find.text('1')),
      findsNothing,
    );
    for (final s in tester.widgetList<ScaleTransition>(
      find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.byType(ScaleTransition),
      ),
    )) {
      expect(s.scale.value, 1);
    }
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(tab).dx, moved);

    final press = await tester.startGesture(
      tester.getCenter(find.byType(AppButton).first),
    );
    await tester.pumpAndSettle();
    expect(_scale(tester, find.byType(AppButton).first), 1);
    await press.up();

    await _show(
      tester,
      _state(false, (v, set) => ToggleOption('알림', value: v, onChanged: set)),
      still: true,
    );
    await tester.tap(find.text('알림'));
    await tester.pumpAndSettle();
    final track =
        tester
                .widget<AnimatedContainer>(find.byType(AnimatedContainer))
                .decoration!
            as BoxDecoration;
    expect(track.color, AppColors.primary);
  });

  testWidgets('입력칸은 밖에서 받은 포커스 노드를 폐기하지 않고 바뀐 노드를 따라간다', (tester) async {
    final first = FocusNode();
    final second = FocusNode();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    Future<void> show(FocusNode? node) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InputBox(label: '이메일', focusNode: node),
        ),
      ),
    );
    BoxDecoration border() =>
        tester
                .widget<AnimatedContainer>(
                  find.descendant(
                    of: find.byType(InputBox),
                    matching: find.byType(AnimatedContainer),
                  ),
                )
                .decoration!
            as BoxDecoration;

    await show(first);
    await show(second);
    second.requestFocus();
    await tester.pumpAndSettle();
    expect((border().border! as Border).top.color, AppColors.primary);

    // 밖에서 노드를 그만 주고 입력칸이 사라져도 받았던 노드는 계속 쓸 수 있다.
    await show(null);
    await tester.pumpWidget(const SizedBox());
    expect(() => first.addListener(() {}), returnsNormally);
    expect(() => second.addListener(() {}), returnsNormally);
  });
}
