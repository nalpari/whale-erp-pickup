import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/cart_extras.dart';
import 'package:pickup/design/sample_cart.dart';
import 'package:pickup/design/screens/cart_screen.dart';
import 'package:pickup/design/screens/home_screen.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/design/screens/menu_detail_screen.dart';
import 'package:pickup/design/screens/store_info_screen.dart';
import 'package:pickup/design/screens/store_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_footer.dart';
import 'package:pickup/widgets/app_icon.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/choice_box.dart';
import 'package:pickup/widgets/dock_scroll.dart';
import 'package:pickup/widgets/empty_view.dart';
import 'package:pickup/widgets/layer_popup.dart';
import 'package:pickup/widgets/motion.dart';
import 'package:pickup/widgets/pay_box.dart';
import 'package:pickup/widgets/product_tiles.dart';
import 'package:pickup/widgets/select_box.dart';
import 'package:pickup/widgets/select_options.dart';
import 'package:pickup/widgets/top_nav.dart';

const _noTime = '예상 픽업시간이 선택되지 않았습니다.';
const _noPay = '결제수단이 선택되지 않았습니다.';
const _agree = '점포가 접수하면 앱에서 취소할 수 없습니다';
const _emptyText = '장바구니에 담은 메뉴가 없습니다.';

Future<void> _show(
  WidgetTester tester,
  Widget home, {
  Size size = const Size(375, 812),
  double text = 1,
  bool still = false,
  double safe = 0,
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
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      navigatorKey: appNav.navigatorKey,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(text),
          disableAnimations: still,
          padding: EdgeInsets.only(bottom: safe),
        ),
        child: app!,
      ),
      home: home,
    ),
  );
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

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(_text(text).first).dy;

Future<void> _tap(WidgetTester tester, Finder of) async {
  await tester.ensureVisible(of);
  await tester.pumpAndSettle();
  await tester.tap(of);
  await tester.pumpAndSettle();
}

/// 보이는 버튼. 제자리([DockSlot])에는 높이를 맞추는 보이지 않는 버튼이 있다.
final _button = find.byType(PayButton).last;

Rect _slot(WidgetTester tester) => tester.getRect(find.byType(DockSlot));

int _amount(WidgetTester tester) => tester.widget<PayButton>(_button).amount;

OrderTile _tile(WidgetTester tester, int at) =>
    tester.widget<OrderTile>(find.byType(OrderTile).at(at));

Iterable<String> _selected(WidgetTester tester) => [
  for (final w in tester.widgetList(find.bySubtype<StatelessWidget>()))
    if (w is ChoiceBox && w.selected)
      w.text
    else if (w is PayBox && w.selected)
      w.text,
];

double _scrolled(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .pixels;

void main() {
  setUp(() => appNav.builder = (_, args) => args! as Widget);

  testWidgets('시안과 자리가 같다', (tester) async {
    await _show(tester, const CartSampleScreen(), size: const Size(375, 3400));
    await _tap(tester, _text('신용/체크카드'));
    // 시안의 자리에서 가짜 상태바 54 와 글자 위 여백을 뺀다.
    // 픽업시간 아래 안내를 없애 그 아래는 시안보다 25 씩 올라간다.
    // 묶음의 위 여백이 가이드 값(22)이라 제목마다 시안보다 3 씩 올라간다.
    for (final (text, y, trim) in [
      ('힘이나는커피생활 신촌점', 149.0, 7.0),
      ('지도보기', 223.0, 5.5),
      ('주문 상품정보', 316.0 - 3, 8.0),
      ('예상 픽업시간 *', 1267.0 - 6, 8.0),
      ('요청 사항', 1469.0 - 6 - 25, 6.5),
      ('포인트 할인', 1624.0 - 9 - 25, 8.0),
      ('할인 금액', 1940.0 - 9 - 25, 7.0),
      ('결제 수단', 2028.0 - 12 - 25, 8.0),
      ('적립혜택', 2521.0 - 15 - 25, 8.0),
      ('점포가 접수하면 앱에서 취소할 수 없습니다.', 2701.0 - 15 - 25, 0.0),
      ('완성된 메뉴는 1시간 동안 보관한 뒤 폐기해요.', 2722.0 - 15 - 25, 0.0),
    ]) {
      // 셋째 줄은 필수인 사이즈를 넣어 시안보다 옵션이 한 줄(29) 많다.
      final more = y > 1000 ? 29 : 0;
      expect(
        _top(tester, text),
        closeTo(y - 54 - trim + more, 2),
        reason: text,
      );
    }
    expect(find.textContaining('30분이 넘는'), findsNothing);
    for (final e in find.byType(SelectBox).evaluate()) {
      expect(e.size, const Size(331, 52));
    }
    for (final e in find.byType(PayBox).evaluate()) {
      expect(e.size, const Size(331, 52));
    }
    // 내용이 화면보다 짧으면 처음부터 제자리에 있다.
    expect(tester.getSize(_button), const Size(331, 68));
    expect(tester.getRect(_button), _slot(tester));
    expect(_slot(tester).top, closeTo(2773 - 54 + 29 - 15 - 25, 2));
    expect(tester.getSize(find.byType(ChoiceBox).first), const Size(105, 47));
  });

  testWidgets('[결제하기]는 떠 있다가 제자리에서 멈추고 다시 올리면 떠 있다', (tester) async {
    await _show(tester, const CartSampleScreen(), safe: 34);
    final header = tester.getRect(find.byType(TopNav));
    final floating = tester.getRect(_button);
    expect(floating, const Rect.fromLTWH(22, 812 - 34 - 68, 331, 68));
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    final height = position.maxScrollExtent;
    // 제자리가 떠 있는 자리에 오는 스크롤 값.
    final stop = _slot(tester).top - floating.top;
    expect(stop, inExclusiveRange(300, height));

    for (final (at, y) in [
      (300.0, floating.top),
      (stop - 1, floating.top),
      (stop, floating.top),
      (stop + 1, floating.top - 1),
      (stop + 40, floating.top - 40),
      (stop - 0.5, floating.top),
      (0.0, floating.top),
    ]) {
      position.jumpTo(at);
      await tester.pump();
      final now = tester.getRect(_button);
      expect(now.top, closeTo(y, 0.01), reason: '$at');
      expect((now.left, now.size), (floating.left, floating.size));
      if (at >= stop) expect(now.top, closeTo(_slot(tester).top, 0.01));
      expect(position.maxScrollExtent, height);
      expect(tester.getRect(find.byType(TopNav)), header);
    }

    // 맨 아래에서는 회사정보가 버튼 아래에 있고 홈 표시줄에 가리지 않는다.
    position.jumpTo(height);
    await tester.pumpAndSettle();
    final footer = tester.getRect(find.byType(AppFooter));
    expect(footer.top, closeTo(tester.getRect(_button).bottom + 25, 0.01));
    expect(footer.bottom, closeTo(812 - 34, 0.01));
    expect(_text('회사정보').hitTestable(), findsOneWidget);
    await tester.tap(_button);
    await tester.pumpAndSettle();
    expect(_text(_noTime), findsOneWidget);
  });

  testWidgets('떠 있을 때만 흰 바탕과 구분선이 있고 아래 내용이 눌리지 않는다', (tester) async {
    await _show(tester, const CartSampleScreen(), safe: 34);
    final dock = find.byWidgetPredicate((w) => '${w.runtimeType}' == '_Dock');
    expect(
      dock,
      paints
        ..rect(color: Colors.white)
        ..rect(color: AppColors.tabLine),
    );
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    expect(dock, isNot(paints..rect(color: AppColors.tabLine)));
  });

  testWidgets('버튼에서 끌어도 스크롤한다', (tester) async {
    await _show(tester, const CartSampleScreen());
    await tester.drag(_button, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_scrolled(tester), greaterThan(200));
    expect(find.byType(LayerPopup), findsNothing);
  });

  testWidgets('내용 길이가 바뀌는 동안에도 버튼이 제자리와 어긋나지 않는다', (tester) async {
    await _show(tester, const CartSampleScreen(), safe: 34);
    final floating = tester.getRect(_button).top;
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    void check() => expect(
      tester.getRect(_button).top,
      closeTo(_slot(tester).top.clamp(double.negativeInfinity, floating), 0.01),
    );
    Future<void> change(VoidCallback act) async {
      act();
      await tester.pump();
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        check();
      }
      await tester.pumpAndSettle();
      check();
    }

    VoidCallback pay(String name) => tester
        .widgetList<PayBox>(find.byType(PayBox))
        .firstWhere((b) => b.text == name)
        .onTap!;
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    check();
    await change(pay('신용/체크카드'));
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    await change(pay('카카오페이'));
    await change(_tile(tester, 0).onDelete);
    await change(_tile(tester, 0).onDelete);
    expect(find.byType(OrderTile), findsOneWidget);
  });

  testWidgets('수량은 1 에서 20 까지고 금액은 (단가 + 옵션) × 수량이다', (tester) async {
    await _show(tester, const CartSampleScreen());
    expect(
      [for (var i = 0; i < 3; i++) _tile(tester, i).total],
      [15600, 6000, 7300],
    );
    expect(_amount(tester), 28900);
    expect(_text('+8,000원'), findsOneWidget);
    expect(_text('+1,300원'), findsNWidgets(2));
    expect(_text('+0원'), findsOneWidget);
    expect(_tile(tester, 0).onMinus, isNull);

    await _tap(tester, find.bySemanticsLabel('수량 더하기').first);
    expect(_tile(tester, 0).total, 31200);
    expect(_amount(tester), 44500);
    expect(_tile(tester, 0).onMinus, isNotNull);

    for (var i = 2; i < 20; i++) {
      _tile(tester, 0).onPlus!();
      await tester.pump();
    }
    expect((_tile(tester, 0).count, _tile(tester, 0).onPlus), (20, null));
    expect(_amount(tester), 15600 * 20 + 13300);
    await tester.pumpAndSettle();
  });

  testWidgets('[옵션변경]은 옵션이 있는 줄에만 있다', (tester) async {
    await _show(tester, const CartSampleScreen());
    expect(
      [for (var i = 0; i < 3; i++) _tile(tester, i).onChangeOption != null],
      [true, false, true],
    );
    expect(_text('옵션변경'), findsNWidgets(2));
  });

  testWidgets('[삭제]는 묻지 않고 바로 지우고 마지막 줄이면 빈 화면이다', (tester) async {
    for (final still in [false, true]) {
      await _show(tester, const CartSampleScreen(), still: still);
      await tester.ensureVisible(_text('삭제').first);
      await tester.pumpAndSettle();
      await tester.tap(_text('삭제').first);
      await tester.pump();
      // 접히는 동안에도 금액은 이미 빠졌다.
      expect(_amount(tester), 13300);
      // 접히는 줄은 다시 눌리지 않는다.
      if (!still) await tester.tap(_text('삭제').first, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(LayerPopup), findsNothing);
      expect(find.byType(OrderTile), findsNWidgets(2));
      expect(_amount(tester), 13300);

      // 맨 아래 줄을 지우면 남은 줄이 마지막 줄이 되고 [메뉴추가]는 그대로 있다.
      await _tap(tester, _text('삭제').last);
      expect(find.byType(OrderTile), findsOneWidget);
      expect(_tile(tester, 0).line, isFalse);
      expect(_text('메뉴추가'), findsOneWidget);
      expect(_text(_emptyText), findsNothing);

      await _tap(tester, _text('삭제'));
      expect(_text(_emptyText), findsOneWidget);
      expect(find.byType(DockScroll), findsNothing);
      expect(find.byType(PointSection), findsNothing);
      expect(find.byType(TopNav), findsOneWidget);
    }
  });

  testWidgets('빈 장바구니는 원 · 글 · 버튼 묶음이 머리줄 아래부터 홈 표시줄 위까지의 가운데에 있다', (
    tester,
  ) async {
    for (final deleted in [false, true]) {
      await _show(
        tester,
        CartSampleScreen(lines: deleted ? sampleCartLines : const []),
        safe: 34,
      );
      if (deleted) {
        for (var i = 0; i < 3; i++) {
          await _tap(tester, _text('삭제').first);
        }
      }
      final top = tester.getRect(find.byType(TopNav)).bottom + 1;
      final group = tester.getRect(find.byType(EmptyView));
      final button = tester.getRect(find.byType(AppButton));
      final icon = tester.getRect(
        find.byWidgetPredicate((w) => w is AppIcon && w.name == 'empty_cart'),
      );
      // 원은 아이콘보다 위아래로 27 크다. 묶음의 위는 원, 아래는 버튼이다.
      expect((icon.top - 27, button.bottom), (group.top, group.bottom));
      expect(group.top - top, closeTo(812 - 34 - group.bottom, 0.01));
      expect(tester.getRect(_text(_emptyText)).center.dx, 187.5);
      expect((icon.center.dx, button.center.dx), (187.5, 187.5));
      expect(button.width, 200);
      expect(find.byType(DockScroll), findsNothing);
    }
  });

  testWidgets('빈 장바구니는 낮은 화면에서 넘치지 않고 스크롤한다', (tester) async {
    await _show(
      tester,
      const CartSampleScreen(lines: []),
      size: const Size(320, 360),
      text: 2,
      safe: 34,
    );
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(AppButton)).bottom, 360 - 34 - 24);
  });

  testWidgets('빈 장바구니의 [점포 둘러보기]는 홈을 열고 이동 기록을 비운다', (tester) async {
    await _show(tester, const Text('처음'));
    appNav.push<void>(
      AppScreen.search,
      args: const BackScope(
        screen: AppScreen.search,
        child: CartSampleScreen(lines: []),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, _text('점포 둘러보기'));
    expect(find.byType(HomeSampleTabs), findsOneWidget);
    expect(find.byType(CartSampleScreen, skipOffstage: false), findsNothing);
    expect(appNav.navigatorKey.currentState!.canPop(), isFalse);
  });

  testWidgets('예상 픽업시간은 두 줄 여섯 칸이고 하나만 선택한다', (tester) async {
    await _show(tester, const CartSampleScreen());
    expect(
      tester.widgetList<ChoiceBox>(find.byType(ChoiceBox)).map((c) => c.text),
      ['지금', '5분', '10분', '15분', '20분', '30분'],
    );
    expect(_selected(tester), isEmpty);
    final boxes = [
      for (var i = 0; i < 6; i++) tester.getRect(find.byType(ChoiceBox).at(i)),
    ];
    for (final (i, box) in boxes.indexed) {
      expect(box.size, const Size(105, 47));
      expect(box.left, 22 + 113.0 * (i % 3));
      expect(box.top, boxes.first.top + (i ~/ 3) * 51);
    }
    // 가로로 넘기는 칸이 없다.
    expect(
      tester
          .widgetList<Scrollable>(find.byType(Scrollable))
          .where((s) => axisDirectionToAxis(s.axisDirection) != Axis.vertical),
      isEmpty,
    );
    for (final name in ['지금', '30분']) {
      await _tap(tester, _text(name));
      expect(_selected(tester), [name]);
    }
  });

  testWidgets('카드사와 할부 칸은 신용/체크카드를 선택했을 때만 보인다', (tester) async {
    await _show(tester, const CartSampleScreen());
    expect(_selected(tester), isEmpty);
    expect(find.byType(CardFields), findsNothing);
    await _tap(tester, _text('신용/체크카드'));
    expect(_selected(tester), ['신용/체크카드']);
    expect(find.byType(CardFields), findsOneWidget);
    await _tap(tester, _text('네이버페이'));
    expect(_selected(tester), ['네이버페이']);
    expect(find.byType(CardFields), findsNothing);
    // 결제수단은 금액을 바꾸지 않는다.
    expect(_amount(tester), 28900);
  });

  testWidgets('[결제하기]는 예상 픽업시간 · 결제수단 순서로 알리고 그 영역으로 옮긴다', (tester) async {
    await _show(tester, const CartSampleScreen());
    final below = tester.getRect(find.byType(TopNav)).bottom;
    Future<void> pay() async {
      await tester.tap(_button);
      await tester.pumpAndSettle();
    }

    await pay();
    expect(_text(_noTime), findsOneWidget);
    expect(_text('취소'), findsNothing);
    await _tap(tester, _text('확인'));
    expect(find.byType(LayerPopup), findsNothing);
    expect(_top(tester, '예상 픽업시간 *'), closeTo(below + 23, 2));

    await _tap(tester, _text('10분'));
    await pay();
    expect(_text(_noPay), findsOneWidget);
    // 뒤로가기로 닫아도 옮긴다.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_top(tester, '결제 수단'), closeTo(below + 23, 2));

    await _tap(tester, _text('카카오페이'));
    await pay();
    expect(_text(_agree), findsOneWidget);
    await _tap(tester, _text('취소'));
    expect(find.byType(LayerPopup), findsNothing);
    expect(_selected(tester), ['10분', '카카오페이']);
  });

  testWidgets('점포명은 매장정보, [메뉴추가]는 매장을 연다', (tester) async {
    await _show(tester, const CartSampleScreen());
    await _tap(tester, _text(sampleCartStore.name));
    expect(find.byType(StoreInfoSampleScreen), findsOneWidget);
    expect(_text(sampleCartAddress), findsOneWidget);
    await appNav.back();
    await tester.pumpAndSettle();
    await _tap(tester, _text('메뉴추가'));
    expect(find.byType(StoreSampleScreen), findsOneWidget);
    expect(_text(sampleCartStore.name), findsWidgets);
  });

  testWidgets('홈 · 매장 · 메뉴상세의 장바구니로 열고 ← 로 돌아온다', (tester) async {
    for (final (screen, type) in const [
      (HomeSampleTabs(), HomeSampleScreen),
      (StoreSampleScreen(open: true), StoreSampleScreen),
      (MenuDetailSampleScreen(), MenuDetailSampleScreen),
    ]) {
      await _show(tester, screen);
      await tester.tap(find.bySemanticsLabel(RegExp('^장바구니')).hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(CartSampleScreen), findsOneWidget, reason: '$type');
      await tester.tap(find.bySemanticsLabel('뒤로가기').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(CartSampleScreen), findsNothing);
      expect(find.byType(type), findsOneWidget);
    }
  });

  testWidgets('낭독기가 선택한 칸과 버튼의 금액을 한 번만 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, const CartSampleScreen());
    await _tap(tester, _text('10분'));
    expect(
      tester.getSemantics(find.bySemanticsLabel('10분')),
      isSemantics(isButton: true, isSelected: true),
    );
    expect(find.bySemanticsLabel(RegExp(r'^결제하기\s*28,900원$')), findsOneWidget);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final pay = find.bySemanticsLabel(RegExp(r'^결제하기\s*28,900원$'));
    expect(pay, findsOneWidget);
    // 읽는 자리도 보이는 자리를 따라간다.
    var node = tester.getSemantics(pay);
    var rect = node.rect;
    while (true) {
      if (node.transform case final t?) {
        rect = MatrixUtils.transformRect(t, rect);
      }
      if (node.parent case final parent?) {
        node = parent;
      } else {
        break;
      }
    }
    expect(rect.center.dy, closeTo(tester.getCenter(_button).dy, 1));
    handle.dispose();
  });

  testWidgets('작은 폰에서 글자를 키워도 넘치지 않고 누르는 칸은 44 이상이다', (tester) async {
    for (final lines in [sampleCartLines, const <SampleCartLine>[]]) {
      for (final text in [1.0, 2.0]) {
        await _show(
          tester,
          CartSampleScreen(lines: lines),
          size: const Size(320, 640),
          text: text,
        );
        if (lines.isNotEmpty) await _tap(tester, _text('신용/체크카드'));
        expect(tester.takeException(), isNull);
        for (final type in [Tappable, CheckOption]) {
          for (final e in find.byType(type).evaluate()) {
            expect(e.size!.height, greaterThanOrEqualTo(44), reason: '$e');
            expect(e.size!.width, greaterThanOrEqualTo(44), reason: '$e');
          }
        }
      }
    }
  });
}
