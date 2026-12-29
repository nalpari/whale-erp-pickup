import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/sample_cart.dart';
import 'package:pickup/design/sample_order.dart';
import 'package:pickup/design/screens/cart_screen.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/design/screens/order_detail_screen.dart';
import 'package:pickup/design/screens/order_done_screen.dart';
import 'package:pickup/design/screens/pay_failed_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/choice_box.dart';
import 'package:pickup/widgets/order_steps.dart';
import 'package:pickup/widgets/pay_box.dart';
import 'package:pickup/widgets/product_tiles.dart';
import 'package:pickup/widgets/top_nav.dart';

const _list = Text('목록');

/// 가이드처럼 목록 위에 [screen] 을 연다.
Future<void> _open(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(375, 812),
  double text = 1,
  double safe = 0,
}) async {
  await tester.runAsync(() async {
    final font = FontLoader(AppText.family);
    for (final w in ['Regular', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Pretendard-$w.otf'));
    }
    await font.load();
  });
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
          padding: EdgeInsets.only(bottom: safe),
        ),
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

Rect _rect(WidgetTester tester, String text) => tester.getRect(_text(text));

Future<void> _tap(WidgetTester tester, Finder of) async {
  await tester.ensureVisible(of);
  await tester.pumpAndSettle();
  await tester.tap(of);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// iOS 왼쪽 끝에서 오른쪽으로 민다.
Future<void> _swipe(WidgetTester tester) async {
  await tester.flingFrom(const Offset(2, 400), const Offset(300, 0), 1500);
  await tester.pumpAndSettle();
}

AppButton _button(WidgetTester tester, String text) =>
    tester.widget(find.widgetWithText(AppButton, text));

List<String> _buttons(WidgetTester tester) => [
  for (final b in tester.widgetList<AppButton>(find.byType(AppButton))) b.text,
];

SampleOrder _order({required int number}) => SampleOrder(
  number: number,
  store: sampleOrder.store,
  photo: sampleOrder.photo,
  lines: sampleOrder.lines,
  times: sampleOrder.times,
  minutes: sampleOrder.minutes,
);

void main() {
  setUp(
    () => appNav.builder = (screen, args) => screen == AppScreen.home
        ? const Material(
            child: BackScope(screen: AppScreen.home, child: _list),
          )
        : args! as Widget,
  );

  group('결제 실패', () {
    testWidgets('시안과 자리가 같다', (tester) async {
      await _open(tester, const PayFailedSampleScreen());
      // 시안의 자리에서 가짜 상태바 54 를 뺀다. 가운데 정렬이라 상태바의 절반은 다시 더한다.
      for (final (text, y, trim) in [
        ('결제가 승인되지 않았어요', 334.0, 8.0),
        ('카드사 응답', 467.0, 0.0),
        ('PG 코드', 502.0, 0.0),
      ]) {
        expect(
          _rect(tester, text).top,
          closeTo(y - 54 + 27 - trim, 2),
          reason: text,
        );
      }
      for (final b in find.byType(AppButton).evaluate()) {
        expect(b.size, const Size(290, 52));
      }
      expect(_rect(tester, '3011').left, _rect(tester, '한도 초과 (현대카드)').left);
      expect(_text('3011'), findsOneWidget);
    });

    testWidgets('[다시 결제하기]는 누를 때마다 횟수가 줄고 0 이면 꺼진다', (tester) async {
      await _open(tester, const PayFailedSampleScreen());
      for (final left in [2, 1]) {
        await _tap(tester, find.text('다시 결제하기 (남은 횟수 $left회)').hitTestable());
      }
      expect(_button(tester, '다시 결제하기 (남은 횟수 0회)').onTap, isNull);
      expect(_button(tester, '다른 수단으로 결제').onTap, isNotNull);
      expect(_button(tester, '주문 취소').onTap, isNotNull);
    });

    testWidgets('승인 직전에 막히면 까닭과 [주문 취소]만 있다', (tester) async {
      await _open(tester, const PayFailedSampleScreen(blocked: true));
      expect(_text('일시품절된 메뉴가 있어요.'), findsOneWidget);
      expect(_text('카드사 응답'), findsNothing);
      expect(_buttons(tester), ['주문 취소']);
      await _tap(tester, _text('주문 취소'));
      expect(find.byType(CartSampleScreen), findsOneWidget);
    });

    testWidgets('[다른 수단으로 결제]는 장바구니의 결제 수단으로 옮긴다', (tester) async {
      await _open(tester, const PayFailedSampleScreen());
      await _tap(tester, _text('다른 수단으로 결제'));
      final below = tester.getRect(find.byType(TopNav)).bottom;
      expect(_rect(tester, '결제 수단').top, closeTo(below + 26, 2));
      expect(
        tester
            .widgetList<ChoiceBox>(find.byType(ChoiceBox))
            .where((c) => c.selected)
            .map((c) => c.text),
        ['5분'],
      );
    });

    testWidgets('← 가 없고 뒤로가기와 [주문 취소]는 장바구니다. 장바구니의 ← 는 목록이다', (tester) async {
      for (final leave in [
        () => _back(tester),
        () => _tap(tester, _text('주문 취소')),
      ]) {
        await _open(tester, const PayFailedSampleScreen());
        expect(tester.widget<TopNav>(find.byType(TopNav)).onBack, isNull);
        await leave();
        expect(find.byType(PayFailedSampleScreen), findsNothing);
        expect(find.byType(CartSampleScreen), findsOneWidget);
        await _back(tester);
        expect(find.byWidget(_list), findsOneWidget);
      }
    });

    testWidgets('iOS 왼쪽 끝 밀기도 장바구니다', (tester) async {
      await _open(tester, const PayFailedSampleScreen());
      await _swipe(tester);
      expect(find.byType(CartSampleScreen), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group('주문 완료', () {
    testWidgets('시안과 자리가 같다', (tester) async {
      await _open(tester, const OrderDoneSampleScreen());
      // 시안의 자리에서 가짜 상태바 54 와 글자 위 여백을 뺀다.
      for (final (text, y, trim) in [
        ('주문을 보냈어요', 131.0, 0.0),
        ('매장에서 접수하면 알림으로 알려드려요.', 161.0, 0.0),
        ('픽업번호', 221.5, 4.5),
        ('5분 후 픽업할게요', 313.5, 4.5),
        ('주문접수', 414.5, 6.5),
        ('매장', 474.0, 0.0),
        ('주문 메뉴', 505.0, 0.0),
        ('결제 금액', 536.0, 0.0),
      ]) {
        expect(
          _rect(tester, text).top,
          closeTo(y - 54 - trim, 1.5),
          reason: text,
        );
      }
      for (final (text, x) in [('홈으로', 22.0), ('주문 상세 보기', 191.5)]) {
        final box = tester.getRect(find.widgetWithText(AppButton, text));
        expect(box, Rect.fromLTWH(x, 728 - 54 + 54, 161.5, 52));
      }
    });

    testWidgets('시안의 문구와 값을 보인다', (tester) async {
      await _open(tester, const OrderDoneSampleScreen());
      for (final text in [
        '#928',
        '힘이나는커피생활 무교점',
        '아메리카노 3개',
        '16,800원',
        ...OrderSteps.names,
      ]) {
        expect(_text(text), findsOneWidget, reason: text);
      }
      expect(find.textContaining('포인트'), findsNothing);
      expect(pickupNotice(0), '지금 픽업할게요');
      expect(pickupNotice(30), '30분 후 픽업할게요');
    });

    testWidgets('서로 다른 메뉴는 주문내역과 같은 「외 N개」로 보인다', (tester) async {
      final mixed = sampleOrders.firstWhere((o) => o.number == 925);
      await _open(tester, OrderDoneSampleScreen(order: mixed));
      expect(mixed.summary, '코튼크림말차라떼 외\u00A02개');
      expect(_text(mixed.summary), findsOneWidget);
      expect(_text('16,900원'), findsOneWidget);
    });

    testWidgets('픽업번호는 네 자리여도 칸을 넘지 않는다', (tester) async {
      for (final (number, width) in [
        (928, 375.0),
        (9999, 375.0),
        (9999, 320.0),
      ]) {
        await _open(
          tester,
          OrderDoneSampleScreen(order: _order(number: number)),
          size: Size(width, 812),
        );
        final box = tester.getRect(
          find.ancestor(
            of: _text('#$number'),
            matching: find.byType(FittedBox),
          ),
        );
        final text = _rect(tester, '#$number');
        expect(box.right, lessThanOrEqualTo(width - 22 + 0.01));
        expect(text.right, lessThanOrEqualTo(width - 22 + 0.01));
        // 세 자리는 시안의 크기 그대로다.
        if (number < 1000) expect(text.height, 54);
      }
    });

    testWidgets('← 가 없고 뒤로가기와 [홈으로]는 홈이다. 홈의 뒤로가기는 목록이다', (tester) async {
      for (final leave in [
        () => _back(tester),
        () => _tap(tester, _text('홈으로')),
      ]) {
        await _open(tester, const OrderDoneSampleScreen());
        expect(tester.widget<TopNav>(find.byType(TopNav)).onBack, isNull);
        await leave();
        expect(find.byType(OrderDoneSampleScreen), findsNothing);
        expect(find.byType(HomeSampleTabs), findsOneWidget);
        await _back(tester);
        expect(find.byWidget(_list), findsOneWidget);
      }
    });

    testWidgets('iOS 왼쪽 끝 밀기는 쓰지 않는다', (tester) async {
      await _open(tester, const OrderDoneSampleScreen());
      await _swipe(tester);
      expect(find.byType(OrderDoneSampleScreen), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('[주문 상세 보기]는 그 주문 상세를 열고 ← 는 그 주문이 맨 위에 있는 주문내역이다', (
      tester,
    ) async {
      for (final leave in [_back, _swipe]) {
        await _open(tester, const OrderDoneSampleScreen());
        await _tap(tester, _text('주문 상세 보기'));
        expect(find.byType(OrderDoneSampleScreen), findsNothing);
        expect(_text('힘이나는커피생활 무교점'), findsOneWidget);
        // 메뉴 줄은 옵션을 뺀 금액이고, 주문금액과 결제 금액은 옵션을 더한 값이다.
        expect(_text('10,500원'), findsOneWidget);
        expect(_text('16,800원'), findsNWidgets(2));
        await leave(tester);
        expect(find.byType(OrderDetailSampleScreen), findsNothing);
        final first = tester.widget<HistoryTile>(
          find.byType(HistoryTile).first,
        );
        expect(first.store, '힘이나는커피생활 무교점');
        expect(first.summary, '아메리카노 3개');
        await _back(tester);
        expect(find.byWidget(_list), findsOneWidget);
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  testWidgets('장바구니의 [동의하고 결제]가 값을 넘기고 뒤로가기로 돌아오지 않는다', (tester) async {
    for (final (time, notice) in [('20분', '20분 후 픽업할게요'), ('지금', '지금 픽업할게요')]) {
      await _open(
        tester,
        const BackScope(screen: AppScreen.search, child: CartSampleScreen()),
      );
      await _tap(tester, find.bySemanticsLabel('수량 더하기').first);
      await _tap(tester, _text(time));
      await _tap(tester, _text('카카오페이'));
      final amount = tester
          .widget<PayButton>(find.byType(PayButton).last)
          .amount;
      await tester.tap(find.byType(PayButton).last);
      await tester.pumpAndSettle();
      await _tap(tester, _text('동의하고 결제'));

      final order = tester
          .widget<OrderDoneSampleScreen>(find.byType(OrderDoneSampleScreen))
          .order;
      expect(order.store, sampleCartStore.name);
      expect(order.amount, amount);
      expect(order.count, 4);
      expect(_text('복숭아 아이스티 4개'), findsOneWidget);
      expect(_text(notice), findsOneWidget);
      await _back(tester);
      expect(find.byType(CartSampleScreen), findsNothing);
      expect(find.byType(HomeSampleTabs), findsOneWidget);
    }
  });

  testWidgets('작은 폰에서 글자를 키워도 넘치지 않고 끝까지 스크롤된다', (tester) async {
    for (final (screen, last) in [
      (const PayFailedSampleScreen(), '주문 취소'),
      (const PayFailedSampleScreen(blocked: true), '주문 취소'),
      (OrderDoneSampleScreen(order: _order(number: 9999)), '주문 상세 보기'),
    ]) {
      await _open(
        tester,
        screen,
        size: const Size(320, 568),
        text: 2,
        safe: 34,
      );
      await tester.ensureVisible(_text(last));
      await tester.pumpAndSettle();
      expect(_text(last).hitTestable(), findsOneWidget);
      expect(_rect(tester, last).bottom, lessThanOrEqualTo(568 - 34));
    }
  });

  testWidgets('낭독기가 진행 단계와 픽업번호를 한 번에 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, const OrderDoneSampleScreen());
    expect(find.bySemanticsLabel('진행 단계 4개 중 1번째, 주문접수'), findsOneWidget);
    expect(find.bySemanticsLabel('제조중'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('픽업번호\n#928\n5분 후')), findsOneWidget);
    handle.dispose();
  });
}
