import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/sample_cart.dart';
import 'package:pickup/design/sample_order.dart';
import 'package:pickup/design/screens/order_detail_screen.dart';
import 'package:pickup/design/screens/receipt_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_icon.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/bottom_nav.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/format.dart';

const _list = Text('목록');

/// 가이드처럼 목록 위에 [screen] 을 연다.
Future<void> _open(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(375, 812),
  double text = 1,
  bool still = false,
  AppScreen kind = AppScreen.addressSearch,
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
          disableAnimations: still,
        ),
        child: app!,
      ),
      onGenerateRoute: (_) => null,
      onGenerateInitialRoutes: (_) => appNav.initialRoutes(AppScreen.home),
    ),
  );
  appNav.push<void>(
    kind,
    args: BackScope(screen: kind, child: screen),
  );
  await tester.pumpAndSettle();
}

String _plain(Widget w) => w is Text
    ? (w.data ?? w.textSpan!.toPlainText(includeSemanticsLabels: false))
          .replaceAll('\u2060', '')
    : '';

/// 붙임 문자를 뺀 글로 찾는다.
Finder _text(String text) => find.byWidgetPredicate((w) => _plain(w) == text);

Rect _rect(WidgetTester tester, String text) =>
    tester.getRect(_text(text).first);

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

/// 화면에 보이는 글을 위에서부터 읽는다. 붙임 문자와 줄바꿈 없는 빈칸은 뺀다.
List<String> _texts(WidgetTester tester) => [
  for (final t in tester.widgetList<Text>(
    find.descendant(
      of: find.byType(ReceiptSampleScreen),
      matching: find.byType(Text),
    ),
  ))
    _plain(t).replaceAll('\u00A0', ' '),
];

SampleOrder _no(int number) =>
    sampleOrders.firstWhere((o) => o.number == number);

SampleCartLine _line(String name, int price, int count) =>
    (name: name, price: price, original: null, options: [], count: count);

SampleOrder _order(
  List<SampleCartLine> lines, {
  Set<String> taxFree = const {},
  int discount = 0,
}) => SampleOrder(
  number: 901,
  store: '가짜커피',
  photo: 'coffee_iced',
  lines: lines,
  times: [DateTime(2026, 1, 2, 3, 4, 5)],
  minutes: 5,
  taxFree: taxFree,
  discount: discount,
);

const _tall = Size(375, 1600);

void main() {
  setUp(
    () => appNav.builder = (screen, args) => screen == AppScreen.home
        ? const Material(
            child: BackScope(screen: AppScreen.home, child: _list),
          )
        : args! as Widget,
  );

  testWidgets('[영수증 보기]로 열고 X 와 뒤로가기로 닫으면 보던 위치로 돌아간다', (tester) async {
    final order = _no(931);
    await _open(
      tester,
      OrderDetailSampleScreen(order: order),
      size: const Size(375, 600),
      kind: AppScreen.search,
    );
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    final button = find.widgetWithText(AppButton, '영수증 보기');
    final at = tester.getRect(button);
    for (final close in [
      () => tester.tap(find.bySemanticsLabel('닫기')),
      () => _back(tester),
    ]) {
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final moving = tester.getTopLeft(find.byType(ReceiptSampleScreen));
      expect(moving.dx, 0);
      expect(moving.dy, greaterThan(0));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(ReceiptSampleScreen)),
        const Rect.fromLTWH(0, 0, 375, 600),
      );
      expect(find.byType(BottomNav), findsNothing);
      expect(find.bySemanticsLabel('뒤로가기'), findsNothing);
      // 열린 주문의 값이다.
      expect(_texts(tester), contains(order.no));
      expect(_rect(tester, '전자 영수증').center.dx, closeTo(187.5, 0.5));
      await close();
      await tester.pumpAndSettle();
      expect(find.byType(ReceiptSampleScreen), findsNothing);
      expect(tester.getRect(button), at);
    }
  });

  testWidgets('「동작 줄이기」면 움직이지 않고 열린다', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _open(
      tester,
      const OrderDetailSampleScreen(),
      still: true,
      kind: AppScreen.search,
    );
    // 움직임이 없어도 새로 연 화면은 잠깐 누른 것을 받지 않는다(빠르게 두 번 누르기 방지).
    await tester.pump(const Duration(milliseconds: 300));
    await _tap(tester, find.widgetWithText(AppButton, '영수증 보기'));
    expect(find.byType(ReceiptSampleScreen), findsOneWidget);
    await _back(tester);
    // 다시 보인 화면은 잠깐 누른 것을 받지 않는다(빠르게 두 번 누르기 방지).
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(AppButton, '영수증 보기'));
    await tester.pump();
    await tester.pump();
    expect(tester.getTopLeft(find.byType(ReceiptSampleScreen)), Offset.zero);
  });

  testWidgets('카드 결제의 줄과 값', (tester) async {
    await _open(tester, const ReceiptSampleScreen(), size: _tall);
    expect(_texts(tester).where((t) => t != ':'), [
      '전자 영수증',
      ...['점포명', '힘이 나는 커피 생활 종로 젊음의 거리점'],
      ...['전화번호', '02-000-0000'],
      ...['주소', '서울특별시 종로구 예시로 1, 1층 (예시동)'],
      ...['대표자', '홍길동'],
      ...['사업자 번호', '000-00-00000'],
      ...['판매 일자', '2026-11-04 09 : 18 : 25'],
      ...['주문번호', '2611040005160029'],
      ...['메뉴', '단가', '수량', '금액'],
      ...['아메리카노', '2,600원', '1개', '2,600원'],
      'ICED',
      'M',
      ...['샷 추가 ×2', '500원', '1개', '+500원'],
      ...['주문 금액', '3,100원'],
      ...['결제 금액', '3,100원'],
      ...['과세 금액', '2,818원'],
      ...['부가세', '282원'],
      ...['카드 결제', '3,100원'],
      ...['카드 번호', '1234-12**-****-****'],
      ...['거래 종류', '신용구매'],
      ...['거래 구분', '일시불'],
      ...['승인 번호', '12345678'],
      ...['승인 일시', '2026-11-04 09 : 18 : 25'],
      ...['매입사명', '행복카드'],
      '전자 영수증 다운로드',
    ]);
  });

  testWidgets('간편결제는 이름 · 승인 번호 · 승인 일시만 보인다', (tester) async {
    for (final (number, name) in [
      (931, '카카오페이'),
      (942, '네이버페이'),
      (917, '토스페이'),
    ]) {
      final order = _no(number);
      await _open(tester, ReceiptSampleScreen(order: order), size: _tall);
      final texts = _texts(tester).where((t) => t != ':').toList();
      expect(texts.sublist(texts.indexOf(name)), [
        ...[name, won(order.amount)],
        ...['승인 번호', '12345678'],
        ...['승인 일시', stamp(order.paidAt).replaceAll('\u00A0', ' ')],
        '전자 영수증 다운로드',
      ]);
    }
  });

  testWidgets('취소한 주문은 「주문취소」를 붙이고 환불이 끝났을 때만 금액과 일시를 보인다', (tester) async {
    for (final (number, refund) in [
      (922, null),
      (911, ['7,000원', '2026-10-21 13 : 16 : 40']),
      (905, ['5,500원', '2026-10-07 20 : 54 : 12']),
    ]) {
      await _open(tester, ReceiptSampleScreen(order: _no(number)), size: _tall);
      final texts = _texts(tester).where((t) => t != ':').toList();
      expect(texts.sublist(1, texts.indexOf('점포명')), [
        '주문취소',
        if (refund != null) ...['취소 금액', refund[0], '취소 일시', refund[1]],
      ]);
      // 원래 영수증은 그대로다.
      expect(texts, containsAll(['주문 금액', '결제 금액', '승인 번호']));
    }
    await _open(tester, const ReceiptSampleScreen(), size: _tall);
    expect(_text('주문취소'), findsNothing);
  });

  test('과세 금액 + 부가세 + 면세 금액 = 결제 금액', () {
    expect(_order([_line('가', 5800, 1)]).tax, (
      supply: 5273,
      vat: 527,
      free: 0,
    ));
    for (final o in [
      sampleOrder,
      ...sampleOrders,
      for (var won = 1; won < 60; won++) _order([_line('가', won, 1)]),
      _order([_line('가', 3500, 3), _line('나', 2300, 1)], taxFree: {'나'}),
      _order([_line('가', 3500, 3)], discount: 1000),
    ]) {
      final tax = o.tax;
      expect(tax.supply + tax.vat + tax.free, o.paid);
      expect((tax.supply / 10 - tax.vat).abs(), lessThan(1));
    }
  });

  testWidgets('면세가 섞이면 면세 금액도 보이고, 면세만이면 세 줄 모두 없고, 할인은 있을 때만 보인다', (
    tester,
  ) async {
    final mixed = [_line('가', 1100, 2), _line('나', 900, 1)];
    for (final (order, rows) in [
      (
        _order(mixed, taxFree: {'나'}),
        [
          ...['주문 금액', '3,100원', '결제 금액', '3,100원'],
          ...['과세 금액', '2,000원', '부가세', '200원', '면세 금액', '900원'],
        ],
      ),
      (
        _order(mixed, taxFree: {'가', '나'}),
        ['주문 금액', '3,100원', '결제 금액', '3,100원'],
      ),
      (
        _order(mixed, discount: 900),
        [
          ...['주문 금액', '3,100원', '할인 금액', '-900원', '결제 금액', '2,200원'],
          ...['과세 금액', '2,000원', '부가세', '200원'],
        ],
      ),
    ]) {
      await _open(tester, ReceiptSampleScreen(order: order), size: _tall);
      final texts = _texts(tester);
      expect(
        texts.sublist(texts.indexOf('주문 금액'), texts.indexOf('카드 결제')),
        rows,
      );
    }
  });

  testWidgets('표의 네 칸은 머리글과 값이 세로로 맞는다', (tester) async {
    final order = SampleOrder(
      number: 901,
      store: '가짜커피',
      photo: 'coffee_iced',
      lines: [
        (
          name: '메뉴 하나',
          price: 12000,
          original: null,
          options: [(name: '샷', price: 500, count: 2)],
          count: 11,
        ),
        _line('메뉴 둘', 900, 1),
      ],
      times: [DateTime(2026)],
      minutes: 0,
    );
    // 나란히 놓일 때와 글자가 커서 아랫줄로 내려갈 때.
    for (final (text, beside) in [(1.0, true), (2.0, false)]) {
      await _open(
        tester,
        ReceiptSampleScreen(order: order),
        size: const Size(375, 3000),
        text: text,
      );
      Rect at(String t) => _rect(tester, t);
      for (final name in ['메뉴 하나', '메뉴 둘']) {
        expect(at(name).left, closeTo(at('메뉴').left, 0.01));
      }
      for (final unit in ['12,000원', '500원', '900원']) {
        expect(at(unit).right, closeTo(at('단가').right, 0.01), reason: unit);
      }
      for (final e in [
        for (final t in ['11개', '1개']) ..._text(t).evaluate(),
      ]) {
        expect(
          tester.getCenter(find.byWidget(e.widget)).dx,
          closeTo(at('수량').center.dx, 0.6),
        );
      }
      for (final total in ['132,000원', '+5,500원']) {
        expect(at(total).right, closeTo(at('금액').right, 0.01));
      }
      expect(at('금액').right, closeTo(375 - 22, 0.01));
      expect(at('메뉴 하나').top < at('12,000원').top - 5, !beside);
    }
  });

  testWidgets('점포명과 주소가 길면 값의 자리에 맞춰 줄이 바뀐다', (tester) async {
    await _open(
      tester,
      const ReceiptSampleScreen(),
      size: const Size(320, 1600),
    );
    final left = _rect(tester, '02-000-0000').left;
    for (final t in ['힘이 나는 커피 생활 종로 젊음의 거리점', '서울특별시 종로구 예시로 1, 1층 (예시동)']) {
      expect(_rect(tester, t).left, left);
      expect(_rect(tester, t).height, closeTo(45, 1));
    }
    // 결제 정보의 값도 같은 자리다.
    expect(_rect(tester, '12345678').left, left);
  });

  testWidgets('버튼은 아래에 고정되고 마지막 줄을 가리지 않는다. 누르면 안내만 보인다', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 34);
    await _open(
      tester,
      const ReceiptSampleScreen(),
      size: const Size(375, 667),
    );
    final button = find.byType(AppButton);
    final at = tester.getRect(button);
    expect(at.bottom, 667 - 34);
    expect(at.height, 52);
    final icon = tester.widget<AppIcon>(
      find.descendant(of: button, matching: find.byType(AppIcon)),
    );
    expect((icon.name, icon.color), ('download', Colors.white));
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -3000),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(button), at);
    expect(_rect(tester, '매입사명').bottom, lessThan(at.top - 11));

    await tester.tap(button);
    await tester.pump();
    expect(_text('영수증이 저장되었습니다.'), findsOneWidget);
    expect(_rect(tester, '영수증이 저장되었습니다.').bottom, lessThan(at.top));
    expect(find.byType(ReceiptSampleScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(_text('영수증이 저장되었습니다.'), findsNothing);
  });

  testWidgets('작은 폰에서 글자를 키우고 글이 길어도 넘치지 않는다', (tester) async {
    const long = '세상에서가장이름이긴커피생활서울특별시중구무교동본점플래그십스토어';
    final order = SampleOrder(
      number: 9999,
      store: long,
      photo: 'coffee_iced',
      lines: const [
        (
          name: long,
          price: 1234567,
          original: null,
          options: [
            (name: long, price: 123456, count: 5),
            (name: long, price: 0, count: null),
          ],
          count: 20,
        ),
        (name: '쿠키', price: 2800, original: null, options: [], count: 1),
      ],
      times: [DateTime(2026, 11, 4, 9, 18)],
      minutes: 0,
      taxFree: const {'쿠키'},
      cancel: (reason: long, refundedAt: DateTime(2026, 11, 4, 9, 30)),
    );
    for (final text in [1.0, 1.3, 2.0, 3.0]) {
      await _open(
        tester,
        ReceiptSampleScreen(order: order),
        size: const Size(320, 568),
        text: text,
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -9000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$text');
      for (final t in ['+2,469,120원', '24,691,340원', '2,800원']) {
        final rect = _rect(tester, t);
        expect(rect.left, greaterThanOrEqualTo(22 - 0.01), reason: '$t $text');
        expect(rect.right, lessThanOrEqualTo(298.01), reason: '$t $text');
      }
    }
  });

  testWidgets('낭독기는 이름과 값을 한 번에 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, const ReceiptSampleScreen(), size: _tall);
    expect(find.bySemanticsLabel('대표자\n홍길동'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('아.*메.*리.*카.*노\n2,600원\n1개\n2,600원')),
      findsOneWidget,
    );
    handle.dispose();
  });
}
