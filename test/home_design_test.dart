import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/design_app.dart';
import 'package:pickup/design/drink.dart';
import 'package:pickup/design/sample_stores.dart';
import 'package:pickup/design/screens/address_screen.dart';
import 'package:pickup/design/screens/home_screen.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/keep_words.dart';
import 'package:pickup/widgets/layer_sheet.dart';
import 'package:pickup/widgets/motion.dart';
import 'package:pickup/widgets/product_tiles.dart';
import 'package:pickup/widgets/small_button.dart';

Future<void> _show(
  WidgetTester tester,
  Widget home, {
  Size size = const Size(375, 1400),
  double text = 1,
  bool still = false,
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
  // 앞의 화면이 navigatorKey 를 따라 넘어오지 않게 비운다.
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
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

final _first = samplePlaces.first;

List<String> _names(WidgetTester tester) => [
  for (final t in tester.widgetList<StoreTile>(find.byType(StoreTile))) t.name,
];

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

/// 시트 안의 글.
Finder _inSheet(String text) =>
    find.descendant(of: find.byType(LayerSheet), matching: find.text(text));

void main() {
  setUp(() => appNav.builder = (_, args) => args! as Widget);

  testWidgets('시안과 칸의 자리와 크기가 같다', (tester) async {
    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    Rect box(String text) => tester.getRect(
      find.ancestor(of: find.text(text), matching: find.byType(Tappable)).first,
    );
    final search = box('매장명, 메뉴검색');
    // 시안(13:1052)을 3배로 받아 검색칸 위(129)부터 잰 거리.
    double at(double y) => y - search.top;
    expect(search.size, const Size(331, 52));
    expect((at(box(_first).top), box(_first).height), (60, 52));
    expect(at(box('영업중').top), 130);
    expect(box('가까운 순').width, closeTo(319 / 3, 0.01));
    final reorder = tester.getRect(find.byType(ReorderTile).first);
    expect((reorder.left, at(reorder.top), reorder.width), (22, 290, 253));
    final store = tester.getRect(find.byType(StoreTile).first);
    expect(at(store.top), 486);
    expect(
      tester.getRect(find.byType(StoreTile).at(1)).top - store.top,
      closeTo(113, 0.5),
    );
  });

  testWidgets('시트의 간격이 시안과 같고 누르는 칸은 겹치지 않는다', (tester) async {
    // 시안의 간격은 글자 위아래 여백(15 크기에서 한쪽 6)을 뺀 값이다.
    const trim = 6.0;
    Rect text(String t) => tester.getRect(_inSheet(t));
    Rect box(String t) => tester.getRect(
      find.ancestor(of: _inSheet(t), matching: find.byType(Tappable)).first,
    );
    double line() => tester
        .getRect(
          find.descendant(
            of: find.byType(LayerSheet),
            matching: find.byType(SingleChildScrollView),
          ),
        )
        .top;
    const guide = '선택한 위치에서 가까운 매장을 보여 줍니다.';

    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    await _tap(tester, '가까운 순');
    final sorts = [for (final s in HomeSort.values) s.label];
    expect(text(sorts[0]).top - line(), 24 - trim);
    for (var i = 1; i < sorts.length; i++) {
      expect(text(sorts[i]).top - text(sorts[i - 1]).top, 37);
      expect(box(sorts[i]).top, box(sorts[i - 1]).bottom);
    }
    final sheet = tester.getRect(find.byType(LayerSheet));
    expect(sheet.bottom - text(sorts.last).bottom, 14 + 34 - trim);
    expect(sheet.height, 230);
    await _tap(tester, sorts.first);

    // 강조된 주소가 처음 · 가운데 · 끝일 때 모두 같은 간격이다.
    for (final at in [0, 1, 3]) {
      await _show(
        tester,
        HomeSampleTabs(place: samplePlaces[at], places: samplePlaces),
      );
      await _tap(tester, samplePlaces[at]);
      expect(text(guide).top - line(), 24 - trim);
      final gray = tester.getRect(
        find
            .ancestor(
              of: _inSheet(samplePlaces[at]),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(box(samplePlaces[at]), gray);
      expect(text(samplePlaces[at]).top - gray.top, 24 - trim);
      expect(gray.bottom - text(samplePlaces[at]).bottom, 24 - trim);
      expect(text(samplePlaces[at]).left - gray.left, 18);
      // 보이는 칸: 강조된 주소는 회색 칸, 나머지는 여백을 뺀 글자.
      Rect seen(String t) => t == samplePlaces[at]
          ? gray
          : Rect.fromLTRB(
              text(t).left,
              text(t).top + trim,
              text(t).right,
              text(t).bottom - trim,
            );
      var above = text(guide).bottom - trim;
      for (final p in samplePlaces) {
        expect(seen(p).top - above, 24, reason: '$at $p');
        above = seen(p).bottom;
      }
      final button = tester.getRect(find.widgetWithText(AppButton, '주소 검색'));
      expect(button.top - above, 34);
      for (var i = 1; i < samplePlaces.length; i++) {
        expect(box(samplePlaces[i]).top, box(samplePlaces[i - 1]).bottom);
      }
    }

    await _show(tester, const HomeSampleTabs());
    await _tap(tester, '설정한 위치가 없습니다');
    expect(text(guide).top - line(), 42 - trim);
    expect(
      tester.getRect(find.widgetWithText(AppButton, '주소 검색')).top -
          text(guide).bottom,
      42 - trim,
    );
  });

  testWidgets('영업중을 켜면 준비중 점포가 제외되고 개수도 바뀐다', (tester) async {
    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    expect(find.byType(StoreTile), findsNWidgets(8));
    expect(find.text('8'), findsOneWidget);

    await _tap(tester, '영업중');
    expect(find.byType(StoreTile), findsNWidgets(6));
    expect(find.text('6'), findsOneWidget);
    expect(
      tester.widgetList<StoreTile>(find.byType(StoreTile)).any((t) => t.closed),
      isFalse,
    );

    await _tap(tester, '영업중');
    expect(find.byType(StoreTile), findsNWidgets(8));
  });

  testWidgets('정렬을 바꾸면 순서와 버튼 글자가 바뀌고 시트가 닫힌다', (tester) async {
    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    expect(_names(tester).take(2), ['힘이나는커피생활 무교점', '고래커피 시청점']);

    await _tap(tester, '가까운 순');
    expect(_inSheet('정렬 방식'), findsOneWidget);
    await _tap(tester, '주문많은 순');
    expect(find.byType(LayerSheet), findsNothing);
    expect(find.text('주문많은 순'), findsOneWidget);
    expect(_names(tester).take(2), ['하루한잔 충정로점', '달빛로스터스 광화문점']);

    await _tap(tester, '주문많은 순');
    await _tap(tester, '찜 많은 순');
    expect(_names(tester).take(2), ['파도에스프레소 명동점', '하루한잔 충정로점']);
  });

  testWidgets('초기화는 정렬과 영업중만 되돌리고 위치는 유지한다', (tester) async {
    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    await _tap(tester, _first);
    await _tap(tester, samplePlaces[2]);
    await _tap(tester, '영업중');
    await _tap(tester, '가까운 순');
    await _tap(tester, '찜 많은 순');

    await _tap(tester, '초기화');
    expect(find.text('가까운 순'), findsOneWidget);
    expect(find.byType(StoreTile), findsNWidgets(8));
    expect(_names(tester).first, '힘이나는커피생활 무교점');
    expect(find.text(samplePlaces[2]), findsOneWidget);
  });

  testWidgets('주소 4개가 별칭 없이 보이고 누르면 기준 위치가 바뀐다', (tester) async {
    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    await _tap(tester, _first);
    for (final p in samplePlaces) {
      expect(_inSheet(p), findsOneWidget);
    }
    Color? color(String p) => tester
        .widget<KeepWordsText>(
          find.ancestor(of: _inSheet(p), matching: find.byType(KeepWordsText)),
        )
        .style
        ?.color;
    expect(color(_first), AppColors.primary);
    expect(color(samplePlaces[1]), AppColors.sub);

    // 수정 화면은 아직 없어 눌러도 그대로다.
    await _tap(tester, '수정');
    expect(find.byType(LayerSheet), findsOneWidget);

    await _tap(tester, samplePlaces[3]);
    expect(find.byType(LayerSheet), findsNothing);
    expect(find.text(samplePlaces[3]), findsOneWidget);
    expect(find.text(_first), findsNothing);
    expect(find.text('58m 도보 1분'), findsOneWidget);
  });

  testWidgets('현재 위치 사용은 버튼 글자를 바꾸고 주소 검색은 주소검색을 연다', (tester) async {
    await _show(tester, const HomeSampleTabs());
    expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
    await _tap(tester, '설정한 위치가 없습니다');
    expect(_inSheet('수정'), findsNothing);
    await _tap(tester, '주소 검색');
    expect(find.byType(LayerSheet), findsNothing);
    expect(find.byType(AddressSampleScreen), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('닫기'));
    await tester.pumpAndSettle();
    expect(find.byType(AddressSampleScreen), findsNothing);
    expect(find.text('설정한 위치가 없습니다'), findsOneWidget);

    await _tap(tester, '설정한 위치가 없습니다');
    await _tap(tester, '현재 위치 사용');
    expect(find.byType(LayerSheet), findsNothing);
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(find.text('가까운 순'), findsOneWidget);
  });

  testWidgets('위치가 없으면 동 주소와 주문많은 순이고 가까운 순은 위치부터 묻는다', (tester) async {
    await _show(tester, const HomeSampleTabs());
    expect(find.text('중구 무교동'), findsOneWidget);
    expect(find.textContaining('도보'), findsNothing);
    expect(find.text('주문많은 순'), findsOneWidget);
    expect(_names(tester).first, '하루한잔 충정로점');

    // 정하지 않고 닫으면 정렬은 그대로다.
    await _tap(tester, '주문많은 순');
    await _tap(tester, '가까운 순');
    expect(_inSheet('위치 설정'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('주문많은 순'), findsOneWidget);

    await _tap(tester, '주문많은 순');
    await _tap(tester, '가까운 순');
    await _tap(tester, '현재 위치 사용');
    expect(find.text('가까운 순'), findsOneWidget);
    expect(_names(tester).first, '힘이나는커피생활 무교점');
    expect(find.text('58m 도보 1분'), findsOneWidget);
  });

  testWidgets('보일 점포가 없을 때의 문구', (tester) async {
    await _show(
      tester,
      HomeSampleTabs(place: _first, stores: [sampleStores.first]),
    );
    await _tap(tester, '영업중');
    expect(find.text('영업중인 매장이 없습니다.'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);

    await _show(tester, HomeSampleTabs(place: _first, stores: const []));
    expect(find.text('주변 매장이 없습니다.'), findsOneWidget);
  });

  testWidgets('시트는 어둠 · 아래로 끌기 · 뒤로가기로 닫힌다', (tester) async {
    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    for (final close in <Future<void> Function()>[
      () => tester.tapAt(const Offset(180, 40)),
      () => tester.fling(find.text('정렬 방식'), const Offset(0, 300), 1500),
      () => tester.binding.handlePopRoute(),
    ]) {
      await _tap(tester, '가까운 순');
      expect(find.byType(LayerSheet), findsOneWidget);
      await close();
      await tester.pumpAndSettle();
      expect(find.byType(LayerSheet), findsNothing);
      expect(find.byType(HomeSampleScreen), findsOneWidget);
    }
  });

  testWidgets('동작 줄이기면 시트가 움직이지 않고 바로 보인다', (tester) async {
    await _show(
      tester,
      HomeSampleTabs(place: _first, places: samplePlaces),
      still: true,
    );
    await tester.tap(find.text('가까운 순'));
    await tester.pump();
    await tester.pump();
    expect(tester.getRect(find.byType(LayerSheet)).bottom, 1400);
  });

  testWidgets('가이드 목록의 시트 세 줄은 홈 위에 시트를 연다', (tester) async {
    runApp(const DesignApp());
    await tester.pumpAndSettle();
    for (final (name, title, rows) in [
      ('위치 설정(주소 없음)', '위치 설정', 0),
      ('위치 설정(주소 있음)', '위치 설정', 4),
      ('정렬 방식', '정렬 방식', 0),
    ]) {
      await tester.scrollUntilVisible(
        find.text(name),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text(name));
      await tester.pumpAndSettle();
      await _tap(tester, name);
      expect(find.byType(HomeSampleScreen), findsOneWidget);
      expect(_inSheet(title), findsOneWidget);
      expect(
        samplePlaces.where((p) => _inSheet(p).evaluate().isNotEmpty),
        hasLength(rows),
      );
      // 뒤로가기는 시트만 닫고, 한 번 더 누르면 목록으로 간다.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LayerSheet), findsNothing);
      expect(find.byType(HomeSampleScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomeSampleScreen), findsNothing);
    }
  });

  testWidgets('작은 폰에서 글자를 키워도 넘치지 않고 주소 목록만 스크롤된다', (tester) async {
    for (final text in [1.0, 2.0, 3.0]) {
      await _show(
        tester,
        HomeSampleTabs(place: _first, places: samplePlaces),
        size: const Size(320, 568),
        text: text,
      );
      expect(tester.takeException(), isNull);
      // 스크롤 끝까지 그려도 넘치지 않는다.
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -6000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, 6000),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(_first));
      await tester.pumpAndSettle();
      await _tap(tester, _first);
      expect(tester.takeException(), isNull);
      final sheet = tester.getRect(find.byType(LayerSheet));
      expect(sheet.top, greaterThanOrEqualTo(0));
      if (text < 2) continue;
      final title = tester.getRect(_inSheet('위치 설정'));
      final button = tester.getRect(find.widgetWithText(AppButton, '주소 검색'));
      expect(button.bottom, lessThanOrEqualTo(568 - 34));
      final row = tester.getRect(_inSheet(samplePlaces.last));
      await tester.drag(
        find.descendant(
          of: find.byType(LayerSheet),
          matching: find.byType(SingleChildScrollView),
        ),
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(_inSheet(samplePlaces.last)).top,
        lessThan(row.top),
      );
      expect(tester.getRect(_inSheet('위치 설정')), title);
      expect(tester.getRect(find.widgetWithText(AppButton, '주소 검색')), button);
    }
  });

  testWidgets('화면 읽기에 선택 상태 · 준비중 · 개수가 전달되고 홈의 누르는 칸은 44 이상이다', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    expect(
      tester.getSemantics(find.text('영업중')),
      isSemantics(
        label: '영업중',
        isButton: true,
        hasToggledState: true,
        isToggled: false,
      ),
    );
    expect(find.bySemanticsLabel('정렬, 가까운 순'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('주변 점포\n8곳')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('준비중\n힘이나는커피생활 무교점')), findsOneWidget);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));

    await _tap(tester, _first);
    expect(
      tester.getSemantics(_inSheet(_first)),
      isSemantics(label: _first, isButton: true, isSelected: true),
    );
    expect(
      tester.getSemantics(_inSheet(samplePlaces[1])),
      isSemantics(isSelected: false),
    );
    handle.dispose();
  });

  testWidgets('재주문 카드의 요약과 사진이 주문내역과 같은 규칙이다', (tester) async {
    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    final cards = tester.widgetList<ReorderTile>(find.byType(ReorderTile));
    expect(
      [for (final c in cards) (c.summary, (c.photo as SampleDrink).name)],
      [
        ('아메리카노 외\u00A02개, 9,300원', 'coffee_iced'),
        ('콘파냐 2개, 7,800원', 'coffee_cream'),
        ('레몬티 1개, 5,500원', 'fruit_tea'),
        ('크림라떼 외\u00A03개, 21,000원', 'coffee_cream'),
        ('콜드브루 1개, 4,900원', 'coffee_black'),
      ],
    );
  });

  testWidgets('재주문 카드 5개를 넘기면 다음 카드가 맨 앞에 멈춘다', (tester) async {
    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    final cards = find.byType(ReorderTile);
    expect(cards, findsNWidgets(5));
    double left(int i) => tester.getRect(cards.at(i)).left;
    double opacity(int i) => tester
        .widget<Opacity>(
          find.ancestor(of: cards.at(i), matching: find.byType(Opacity)).first,
        )
        .opacity;
    expect((left(0), opacity(0), opacity(1)), (22, 1, 0.4));

    await tester.fling(cards.first, const Offset(-120, 0), 800);
    await tester.pumpAndSettle();
    expect(left(1), closeTo(22, 0.5));
    expect(opacity(1), closeTo(1, 0.01));
    // 준비중 점포는 재주문 대신 눌리지 않는 「준비중」이다.
    final closed = tester.widget<SmallButton>(
      find.descendant(of: cards.at(1), matching: find.byType(SmallButton)),
    );
    expect((closed.text, closed.onTap), ('준비중', null));

    for (var i = 0; i < 4; i++) {
      await tester.fling(
        find.byType(ReorderTile).at((i + 1).clamp(0, 4)),
        const Offset(-120, 0),
        800,
      );
      await tester.pumpAndSettle();
    }
    expect(left(4), closeTo(22, 0.5));
  });

  testWidgets('탭이 넘어가는 도중에 다른 탭을 눌러도 본문이 사라지지 않는다', (tester) async {
    await _show(tester, HomeSampleTabs(place: _first, places: samplePlaces));
    final body = find.ancestor(
      of: find.byWidgetPredicate(
        (w) => w is IndexedStack && w.children.length == 4,
      ),
      matching: find.byType(Opacity),
    );
    double opacity() => tester.widget<Opacity>(body.first).opacity;

    // 홈 → 마이페이지가 막 시작했을 때 주문내역을 누른다.
    await tester.tap(find.text('마이페이지').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('주문내역').last);
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      expect(opacity(), greaterThan(0.3));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(opacity(), 1);
  });
}
