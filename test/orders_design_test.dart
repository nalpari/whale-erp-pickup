import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/drink.dart';
import 'package:pickup/design/order_tabs.dart';
import 'package:pickup/design/sample_order.dart';
import 'package:pickup/design/screens/components.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/design/screens/order_detail_screen.dart';
import 'package:pickup/design/screens/orders_screen.dart';
import 'package:pickup/design/screens/receipt_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_icon.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/badges.dart';
import 'package:pickup/widgets/bottom_nav.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/empty_view.dart';
import 'package:pickup/widgets/order_steps.dart';
import 'package:pickup/widgets/product_tiles.dart';
import 'package:pickup/widgets/refresh_button.dart';
import 'package:pickup/widgets/top_nav.dart';

const _list = Text('목록');
const _tabs = HomeSampleTabs(tab: SampleTab.orders);

/// 가이드처럼 목록 위에 [screen] 을 연다.
Future<void> _open(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(375, 812),
  double text = 1,
  bool still = false,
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
    AppScreen.search,
    args: BackScope(screen: AppScreen.search, child: screen),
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

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// 상태 칸. 뱃지와 단계에도 같은 글이 있어 처음 것을 누른다.
Future<void> _choose(WidgetTester tester, String tab) async {
  await tester.tap(_text(tab).first);
  await tester.pumpAndSettle();
}

List<HistoryTile> _tiles(WidgetTester tester) =>
    tester.widgetList<HistoryTile>(find.byType(HistoryTile)).toList();

List<String> _badges(WidgetTester tester) => [
  for (final b in tester.widgetList<Badges>(find.byType(Badges)))
    b.badges.map((b) => b.name).join('+'),
];

/// 단계 이름의 글자. 이름 순서대로다.
List<TextStyle> _steps(WidgetTester tester, Finder within) => [
  for (final name in OrderSteps.names)
    tester
        .widget<Text>(
          find.descendant(
            of: find
                .descendant(of: within, matching: find.byType(OrderSteps))
                .first,
            matching: _text(name),
          ),
        )
        .style!,
];

SampleOrder _find(bool Function(SampleOrder) test) =>
    sampleOrders.firstWhere(test);

void main() {
  setUp(
    () => appNav.builder = (screen, args) => screen == AppScreen.home
        ? const Material(
            child: BackScope(screen: AppScreen.home, child: _list),
          )
        : args! as Widget,
  );

  group('주문내역', () {
    testWidgets('시안과 자리가 같다', (tester) async {
      await _open(tester, _tabs);
      expect(
        _rect(tester, '최근 1년까지의 이력만 조회 가능합니다.').top,
        closeTo(55 + 18 - 6, 1),
      );
      final boxes = [
        for (final t in ['주문·제조', '픽업완료', '주문취소'])
          tester.getRect(
            find
                .ancestor(
                  of: _text(t).first,
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          ),
      ];
      expect(boxes.map((b) => b.height), everyElement(52));
      expect(boxes.map((b) => b.top), everyElement(closeTo(102, 1)));
      expect(boxes.map((b) => b.width), everyElement(closeTo(106.3, 1)));
      expect(boxes[1].left - boxes[0].right, closeTo(6, 0.01));
      // 첫 카드는 시안처럼 뱃지가 있고 높이가 220 이다. 사이에 회색이 10 보인다.
      final cards = [
        for (final e in find.byType(HistoryTile).evaluate())
          tester.getRect(find.byWidget(e.widget)),
      ];
      expect(cards.first.top, closeTo(188, 1));
      expect(cards.first.height, closeTo(220, 1));
      expect(cards[1].top - cards.first.bottom, 10);
      final date = _rect(tester, '26.11.04 09:31');
      expect(date.top, closeTo(188 + 68 + 24 + 40 - 5.5, 1));
      expect(date.left, 22 + 84 + 28);
      expect(
        _rect(tester, '코튼크림말차라떼 3개').top,
        closeTo(188 + 68 + 24 + 62 - 6, 1),
      );
      expect(_rect(tester, '힘이나는 커피생활 종로점').left, 134 + 16);

      await _choose(tester, '픽업완료');
      expect(
        tester.getSize(find.byType(HistoryTile).first).height,
        closeTo(200, 1),
      );
      expect(
        _rect(tester, '26.10.28 12:06').top,
        closeTo(188 + 68 + 24 + 8 - 5.5, 1),
      );
    });

    testWidgets('칸마다 그 상태의 주문만 최근 순으로 보인다', (tester) async {
      await _open(tester, _tabs, size: const Size(375, 1400));
      expect(tester.widget<TopNav>(find.byType(TopNav)).onBack, isNull);
      expect(tester.widget<BottomNav>(find.byType(BottomNav)).index, 2);
      expect(_badges(tester), ['주문접수', '제조중', '제조중', '제조완료']);
      expect(_tiles(tester).map((t) => t.date), [
        '26.11.04 09:31',
        '26.11.04 09:18',
        '26.11.04 09:12',
        '26.11.04 08:52',
      ]);

      await _choose(tester, '픽업완료');
      expect(_badges(tester), isEmpty);
      expect(_tiles(tester).map((t) => t.step), [3, 3, 3]);
      expect(_tiles(tester).map((t) => t.date), [
        '26.10.28 12:06',
        '26.10.15 15:40',
        '26.09.30 08:20',
      ]);

      await _choose(tester, '주문취소');
      expect(_badges(tester), isEmpty);
      expect(_tiles(tester).map((t) => t.canceled), everyElement(isTrue));
      expect(_tiles(tester).map((t) => t.date), [
        '26.11.03 18:05',
        '26.10.21 13:10',
        '26.10.07 20:44',
      ]);
      // 칸 하나와 사진 위 셋.
      expect(_text('주문취소'), findsNWidgets(4));
    });

    testWidgets('지금 단계까지 파랗고 지금 단계만 굵다. 취소하면 모두 회색이다', (tester) async {
      await _open(tester, _tabs, size: const Size(375, 1400));
      final making = _steps(tester, find.byType(HistoryTile).at(1));
      expect(making.map((s) => s.color), [
        AppColors.step,
        AppColors.step,
        AppColors.sub,
        AppColors.sub,
      ]);
      expect(making.map((s) => s.fontWeight), [
        FontWeight.w400,
        FontWeight.w700,
        FontWeight.w400,
        FontWeight.w400,
      ]);
      await _choose(tester, '주문취소');
      final canceled = _steps(tester, find.byType(HistoryTile).at(1));
      expect(canceled.map((s) => s.color), everyElement(AppColors.sub));
      expect(canceled.map((s) => s.fontWeight), everyElement(FontWeight.w400));
    });

    testWidgets('카드는 그 주문의 상세를 열고 다녀와도 칸과 스크롤 위치가 유지된다', (tester) async {
      await _open(tester, _tabs, size: const Size(375, 600));
      await _choose(tester, '주문취소');
      await tester.drag(find.byType(HistoryTile).first, const Offset(0, -250));
      await tester.pumpAndSettle();
      final at = tester.getTopLeft(find.byType(HistoryTile).at(1));
      await tester.tap(_text('더블샷 아메리카노 2개'));
      await tester.pumpAndSettle();
      expect(find.byType(OrderDetailSampleScreen), findsOneWidget);
      expect(_text('픽업번호: #911 (주문취소)'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('뒤로가기'));
      await tester.pumpAndSettle();
      expect(find.byType(OrderDetailSampleScreen), findsNothing);
      expect(tester.getTopLeft(find.byType(HistoryTile).at(1)), at);
      expect(_tiles(tester).map((t) => t.canceled), everyElement(isTrue));
      await _back(tester);
      expect(find.byWidget(_list), findsOneWidget);
    });

    testWidgets('주문이 없으면 안내를 보인다', (tester) async {
      await _open(
        tester,
        const HomeSampleTabs(tab: SampleTab.orders, orders: []),
      );
      for (final tab in ['주문·제조', '픽업완료', '주문취소']) {
        await _choose(tester, tab);
        expect(find.byType(HistoryTile), findsNothing);
        expect(_text('주문 내역이 없습니다.'), findsOneWidget);
        expect(_text('매장에서 메뉴를 선택해 픽업 주문할 수 있습니다.'), findsOneWidget);
      }
    });

    testWidgets('비었을 때의 안내는 남는 자리의 세로 가운데에 있다', (tester) async {
      for (final size in [const Size(375, 812), const Size(402, 874)]) {
        await _open(
          tester,
          const HomeSampleTabs(tab: SampleTab.orders, orders: []),
          size: size,
        );
        for (final tab in ['주문·제조', '픽업완료', '주문취소']) {
          await _choose(tester, tab);
          final group = tester.getRect(find.byType(EmptyView));
          // 회색 띠(10)와 그 아래 선(1)부터 하단 메뉴 위까지다.
          final top =
              tester.getRect(find.byType(OrderTabBar)).bottom + 23 + 1 + 10 + 1;
          final bottom = tester.getRect(find.byType(BottomNav)).top;
          // 묶음의 아래 5 는 마지막 줄의 글자 아래 여백이다.
          expect(group.top - top, closeTo(bottom - (group.bottom - 5), 0.6));
          expect(group.center.dx, size.width / 2);
        }
      }
    });

    testWidgets('작은 화면과 큰 글자에서는 빈 안내까지 스크롤된다', (tester) async {
      for (final text in [1.0, 2.0, 3.0]) {
        await _open(
          tester,
          const HomeSampleTabs(tab: SampleTab.orders, orders: []),
          size: const Size(320, 400),
          text: text,
        );
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -9000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final last = _rect(tester, '매장에서 메뉴를 선택해 픽업 주문할 수 있습니다.');
        final nav = tester.getRect(find.byType(BottomNav));
        expect(last.bottom, closeTo(nav.top - 24, 0.6));
      }
    });

    testWidgets('서로 다른 메뉴는 「외 N개」로 보이고 상세와 영수증까지 이어진다', (tester) async {
      final mixed = _find((o) => o.number == 925);
      expect(mixed.count, 3);
      expect(mixed.amount, 7300 + 4800 * 2);
      // 옵션만 다르면 한 가지 메뉴다.
      expect(_find((o) => o.number == 931).summary, '코튼크림말차라떼 3개');

      await _open(tester, _tabs, size: const Size(375, 1400));
      final tile = find.byType(HistoryTile).at(2);
      final summary = _text('코튼크림말차라떼 외\u00A02개');
      expect(find.descendant(of: tile, matching: summary), findsOneWidget);
      final photo = find.descendant(
        of: tile,
        matching: find.byType(SampleDrink),
      );
      expect(tester.widget<SampleDrink>(photo).name, 'coffee_latte');

      await tester.tap(summary);
      await tester.pumpAndSettle();
      final prices = ['6,000원', '+1,300원', '7,000원', '+2,600원', '16,900원'];
      for (final text in ['코튼크림말차라떼', '아메리카노', ...prices]) {
        expect(_text(text), findsWidgets, reason: text);
      }
      await tester.ensureVisible(_text('영수증 보기'));
      await tester.tap(_text('영수증 보기'));
      await tester.pumpAndSettle();
      expect(find.byType(ReceiptSampleScreen), findsOneWidget);
      for (final text in [
        '코튼크림말차라떼',
        '아메리카노',
        ...prices,
        '15,364원',
        '1,536원',
      ]) {
        expect(_text(text), findsWidgets, reason: text);
      }
    });

    testWidgets('홈에서 주문내역으로 갈 때 사이의 찜은 보이지 않는다', (tester) async {
      await _open(tester, const HomeSampleTabs());
      await tester.tap(_text('주문내역'));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_text('즐겨찾기'), findsNothing);
      }
      await tester.pumpAndSettle();
      expect(find.byType(OrdersSampleScreen), findsOneWidget);
    });
  });

  group('주문상세', () {
    testWidgets('시안과 자리가 같다', (tester) async {
      await _open(
        tester,
        const OrderDetailSampleScreen(),
        size: const Size(375, 1200),
      );
      // 시안의 자리에서 가짜 상태바 54 를 뺀 값과 글자 위 여백.
      // 묶음의 위 여백이 가이드 값(22)이라 제목 둘에서 시안보다 2 씩 올라간다.
      for (final (text, y, trim) in [
        ('09:18', 125 + 32 + 22, 5.0),
        ('힘이 나는 커피 생활 종로 젊음의 거리점', 125 + 87 + 33, 7.0),
        ('결제 완료일 : 26.11.04 09:18', 125 + 87 + 63, 6.0),
        ('주문번호 : 2611040005160029', 125 + 87 + 86, 6.0),
        ('예상 픽업 시간', 421 + 32, 8.0),
        ('09:48에 픽업합니다.', 421 + 64, 6.0),
        ('요청 사항', 528 + 32, 8.0),
        ('얼음 많이 넣어 주세요.', 528 + 64, 6.0),
        ('아메리카노', 637 + 32, 7.0),
        ('ICED', 637 + 87, 6.0),
        ('M', 637 + 114, 6.0),
        ('샷 추가 ×2', 637 + 141, 6.0),
        ('주문금액', 823 + 24, 7.0),
        ('결제 금액', 823 + 85, 7.0),
      ]) {
        expect(_rect(tester, text).top, closeTo(y - trim, 1.6), reason: text);
      }
      final button = tester.getRect(find.byType(AppButton));
      expect(button.top, closeTo(125 + 87 + 125, 1.6));
      // 좌우 여백은 가이드 값 22 다(시안은 24).
      expect(button.size, const Size(331, 52));
      final icon = tester.getRect(
        find.descendant(
          of: find.byType(RefreshButton),
          matching: find.byType(AppIcon),
        ),
      );
      expect(icon.right, 375 - 22);
      expect(icon.center.dy, closeTo(55 + 30, 1));
    });

    testWidgets('금액은 메뉴와 옵션과 수량으로 계산한다', (tester) async {
      expect(sampleDetail.amount, 2600 + 500);
      expect(sampleOrder.amount, 16800);
      await _open(
        tester,
        const OrderDetailSampleScreen(),
        size: const Size(375, 1200),
      );
      for (final (text, n) in [
        ('2,600원', 2),
        ('500원', 1),
        ('+500원', 1),
        ('1개', 2),
        ('3,100원', 2),
      ]) {
        expect(_text(text), findsNWidgets(n), reason: text);
      }

      // 옵션이 다른 두 줄: (6,000 + 1,300) × 2 + (6,000 + 1,300 + 300) × 1.
      final two = _find((o) => o.lines.length == 2);
      expect(two.amount, 22200);
      await _open(
        tester,
        OrderDetailSampleScreen(order: two),
        size: const Size(375, 1200),
      );
      for (final (text, n) in [
        ('12,000원', 1),
        ('+2,600원', 1),
        ('+1,300원', 1),
        ('+300원', 1),
        ('보통', 1),
        ('+0원', 0),
        ('22,200원', 2),
      ]) {
        expect(_text(text), findsNWidgets(n), reason: text);
      }
    });

    testWidgets('지난 단계의 시각만 보인다', (tester) async {
      await _open(tester, const OrderDetailSampleScreen());
      final steps = find.byType(OrderSteps);
      expect(
        [
          for (final t in tester.widgetList<Text>(
            find.descendant(of: steps, matching: find.byType(Text)),
          ))
            _plain(t),
        ],
        ['주문접수', '09:18', '제조중', '09:20', '제조완료', '픽업완료'],
      );
    });

    testWidgets('취소한 주문은 회색 단계와 (주문취소)와 환불 상태를 보인다', (tester) async {
      for (final (order, reason, refund) in [
        (_find((o) => o.number == 922), null, '환불 처리 중'),
        (_find((o) => o.number == 911), '재료가 소진되었습니다', '환불 완료'),
        (
          _find((o) => o.number == 905),
          '매장이 주문을 확인하지 못해 자동으로 취소되었습니다.',
          '환불 완료',
        ),
      ]) {
        await _open(
          tester,
          OrderDetailSampleScreen(order: order),
          size: const Size(375, 1300),
        );
        expect(_text('픽업번호: #${order.number} (주문취소)'), findsOneWidget);
        expect(_text('주문취소'), findsOneWidget);
        expect(_text(refund), findsOneWidget);
        if (reason != null) expect(_text(reason), findsOneWidget);
        expect(
          _steps(
            tester,
            find.byType(OrderDetailSampleScreen),
          ).map((s) => s.color),
          everyElement(AppColors.sub),
        );
        expect(find.textContaining('영업일'), findsNothing);
      }
    });

    testWidgets('새로고침은 한 바퀴 돌고 「동작 줄이기」면 돌지 않는다', (tester) async {
      for (final still in [false, true]) {
        await _open(tester, const OrderDetailSampleScreen(), still: still);
        double turns() => tester
            .widget<RotationTransition>(
              find.descendant(
                of: find.byType(RefreshButton),
                matching: find.byType(RotationTransition),
              ),
            )
            .turns
            .value;
        await tester.tap(find.bySemanticsLabel('새로고침'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(turns(), still ? 0 : greaterThan(0));
        await tester.pump(const Duration(milliseconds: 400));
        expect(turns(), still ? 0 : 1);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('요청사항이 없으면 제목만 있고 묶음의 높이는 같다', (tester) async {
      double height(String title) => tester
          .getSize(
            find
                .ancestor(of: _text(title), matching: find.byType(Container))
                .first,
          )
          .height;
      await _open(
        tester,
        OrderDetailSampleScreen(order: _find((o) => o.note.isEmpty)),
      );
      expect(height('요청 사항'), closeTo(height('예상 픽업 시간'), 1));
    });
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
      times: [for (var i = 0; i < 4; i++) DateTime(2026, 11, 4, 9, 18 + i)],
      minutes: 0,
      note: '얼음은 적게 넣어 주시고 $long 앞에서 받을게요. ' * 3,
    );
    final canceled = SampleOrder(
      number: 9999,
      store: long,
      photo: 'coffee_iced',
      lines: order.lines,
      times: order.times.sublist(0, 2),
      minutes: 0,
      note: order.note,
      cancel: (reason: long * 2, refundedAt: null),
    );
    for (final text in [1.0, 1.3, 2.0]) {
      for (final o in [order, canceled]) {
        await _open(
          tester,
          OrderDetailSampleScreen(order: o),
          size: const Size(320, 568),
          text: text,
        );
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -9000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_rect(tester, '결제 금액').right, lessThanOrEqualTo(320 - 24));
      }
      await _open(
        tester,
        HomeSampleTabs(tab: SampleTab.orders, orders: [order, canceled]),
        size: const Size(320, 568),
        text: text,
      );
      await _choose(tester, '픽업완료');
      // 이름이 길어도 줄임표 없이 「외 20개」까지 카드 안에 보인다.
      final summary = _text('$long 외\u00A020개');
      final line = tester.widget<Text>(summary);
      expect((line.maxLines, line.overflow), (null, null));
      expect(tester.getRect(summary).right, lessThanOrEqualTo(320 - 22));
      expect(
        tester.getRect(summary).bottom,
        lessThan(tester.getRect(find.byType(HistoryTile)).bottom),
      );
      await _choose(tester, '주문취소');
      expect(find.byType(HistoryTile), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('낭독기가 단계와 시각을 한 번에 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, const OrderDetailSampleScreen());
    expect(
      find.bySemanticsLabel('진행 단계 4개 중 2번째, 제조중, 주문접수 09:18, 제조중 09:20'),
      findsOneWidget,
    );
    await _open(
      tester,
      OrderDetailSampleScreen(order: _find((o) => o.number == 922)),
    );
    expect(find.bySemanticsLabel('주문취소, 주문접수 18:05'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('컴포넌트 화면의 「뱃지」에 가이드가 쓰는 뱃지가 모두 있다', (tester) async {
    await _open(tester, const ComponentsPage(), size: const Size(375, 9000));
    for (final (name, color) in [
      ('신메뉴', 0xFF4C4DDC),
      ('HOT', 0xFFDC2F43),
      ('ICE', 0xFF4FBFFF),
      ('주문접수', 0xFF132F62),
      ('제조중', 0xFF1A9288),
      ('제조완료', 0xFFD05B17),
    ]) {
      final text = find
          .descendant(of: find.byType(Badges), matching: find.text(name))
          .first;
      expect(tester.widget<Text>(text).style!.fontWeight, FontWeight.w600);
      final box = find
          .ancestor(of: text, matching: find.byType(DecoratedBox))
          .first;
      expect(
        (tester.widget<DecoratedBox>(box).decoration as BoxDecoration).color,
        Color(color),
        reason: name,
      );
      expect(tester.getSize(box).height, 20, reason: name);
    }
    expect(find.byType(ClosedBadge), findsOneWidget);
    expect(find.byType(SectionCount), findsNWidgets(3));
  });
}
