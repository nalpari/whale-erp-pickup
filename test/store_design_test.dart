import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/design_app.dart';
import 'package:pickup/design/sample_menu.dart';
import 'package:pickup/design/sample_stores.dart';
import 'package:pickup/design/screens/favorites_screen.dart';
import 'package:pickup/design/screens/home_screen.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/design/screens/search_screen.dart';
import 'package:pickup/design/screens/store_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_footer.dart';
import 'package:pickup/widgets/app_icon.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/bottom_nav.dart';
import 'package:pickup/widgets/motion.dart';
import 'package:pickup/widgets/product_tiles.dart';
import 'package:pickup/widgets/top_nav.dart';

const _place = '서울 서대문구 연세로5다길 22';
const _home = HomeSampleTabs(place: _place, places: samplePlaces);
const _open = StoreSampleScreen(open: true);
const _closed = StoreSampleScreen(open: false);
const _band = '지금은 준비중입니다.';

Future<void> _show(
  WidgetTester tester,
  Widget home, {
  Size size = const Size(375, 812),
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

Rect _box(WidgetTester tester, Finder of) => tester.getRect(
  find.ancestor(of: of, matching: find.byType(Tappable)).first,
);

/// 분류 탭. 같은 이름의 제목도 있어 누르는 칸 안의 글자만 찾는다.
Finder _tab(String name) => find.ancestor(
  of: find.text(name),
  matching: find.byWidgetPredicate((w) => w is Tappable && w.selected != null),
);

/// 눌리는 것 가운데 낭독기 이름으로 찾는다.
Finder _label(String name) => find.bySemanticsLabel(name).hitTestable();

/// 하단 메뉴 한 칸.
Finder _menu(String name) =>
    find.descendant(of: find.byType(BottomNav), matching: find.text(name));

/// 선택된 분류 탭.
String _picked(WidgetTester tester) => [
  for (final (name, _) in sampleCategories)
    if (tester.widget<Tappable>(_tab(name)).selected!) name,
].single;

ScrollPosition _scroll(WidgetTester tester) => tester
    .widget<CustomScrollView>(find.byType(CustomScrollView))
    .controller!
    .position;

/// 목록 안의 분류 제목.
Finder _title(String name) => find.byWidgetPredicate(
  (w) => w is Text && w.style == AppText.headline && _plain(w) == name,
);

String _plain(Text t) =>
    (t.data ?? t.textSpan!.toPlainText()).replaceAll('\u2060', '');

double _scale(WidgetTester tester, Finder bump) => tester
    .widget<ScaleTransition>(
      find.descendant(of: bump, matching: find.byType(ScaleTransition)).first,
    )
    .scale
    .value;

void main() {
  setUp(() => appNav.builder = (_, args) => args! as Widget);

  group('하단 탭 옮기기', () {
    /// 지금 보이는 화면의 진하기와 옆으로 밀린 거리.
    (double, double) look(WidgetTester tester) {
      final stack = find.byType(IndexedStack);
      final opacity = tester.widget<Opacity>(
        find.ancestor(of: stack, matching: find.byType(Opacity)).first,
      );
      return (opacity.opacity, tester.getTopLeft(stack).dx);
    }

    testWidgets('가운데만 누른 쪽에서 조금 밀려 들어오고 200ms 안에 끝난다', (tester) async {
      await _show(tester, _home);
      final nav = tester.getRect(find.byType(BottomNav));
      for (final (name, type, side) in [
        ('찜', FavoritesSampleScreen, 1),
        ('홈', HomeSampleScreen, -1),
      ]) {
        await tester.tap(_menu(name));
        await tester.pump();
        var faded = false;
        for (var ms = 0; ms < 200; ms += 10) {
          await tester.pump(const Duration(milliseconds: 10));
          final (opacity, dx) = look(tester);
          if (opacity < 0.95) faded = true;
          expect(dx.abs(), lessThanOrEqualTo(AppMotion.tabShift));
          if (find.byType(type).evaluate().isNotEmpty) {
            expect(dx * side, greaterThanOrEqualTo(0));
          }
          expect(tester.getRect(find.byType(BottomNav)), nav);
        }
        expect(faded, isTrue);
        expect(look(tester), (1, 0));
        expect(find.byType(type), findsOneWidget);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('누르거나 선택해도 아이콘과 글자는 움직이지 않고 색만 바뀐다', (tester) async {
      await _show(tester, _home);
      final nav = find.byType(BottomNav);
      final icons = find.descendant(of: nav, matching: find.byType(AppIcon));
      final names = find.descendant(of: nav, matching: find.byType(Text));
      // 누르는 효과의 배율까지 더한 화면의 자리다.
      List<Rect> rects() => [
        for (final of in [icons, names])
          for (var i = 0; i < 4; i++) tester.getRect(of.at(i)),
      ];
      final before = rects();
      final press = await tester.startGesture(tester.getCenter(_menu('찜')));
      for (var ms = 0; ms < 200; ms += 20) {
        await tester.pump(const Duration(milliseconds: 20));
        expect(rects(), before);
      }
      await press.up();
      for (var ms = 0; ms < 300; ms += 10) {
        await tester.pump(const Duration(milliseconds: 10));
        expect(rects(), before);
      }
      expect(tester.widget<AppIcon>(icons.at(0)).color, AppColors.tabOff);
      expect(tester.widget<AppIcon>(icons.at(1)).color, AppColors.dark);
      expect(find.byType(FavoritesSampleScreen), findsOneWidget);
    });

    testWidgets('빠르게 번갈아 눌러도 마지막에 누른 탭에서 멈춘다', (tester) async {
      await _show(tester, _home);
      for (var i = 0; i < 9; i++) {
        final (before, _) = look(tester);
        await tester.tap(_menu(i.isEven ? '찜' : '홈'));
        await tester.pump();
        // 다시 눌러도 보이던 데서 이어진다.
        expect(look(tester).$1, closeTo(before, 0.01));
        await tester.pump(const Duration(milliseconds: 25));
      }
      await tester.pumpAndSettle();
      expect(find.byType(FavoritesSampleScreen), findsOneWidget);
      expect(look(tester), (1, 0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('다녀와도 스크롤 · 검색어 · 정렬이 유지된다', (tester) async {
      await _show(tester, _home, size: const Size(375, 667));
      await tester.drag(find.byType(StoreTile).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      final at = tester.getTopLeft(find.byType(StoreTile).first);
      await tester.tap(_menu('찜'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '무교점');
      await tester.pumpAndSettle();
      await tester.tap(find.text('가까운 순'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('가나다 순'));
      await tester.pumpAndSettle();
      await tester.tap(_menu('홈'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(StoreTile).first), at);
      await tester.tap(_menu('찜'));
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
      expect(find.text('가나다 순'), findsOneWidget);
    });

    testWidgets('동작 줄이기면 바로 바뀐다', (tester) async {
      await _show(tester, _home, still: true);
      await tester.tap(_menu('찜'));
      await tester.pump();
      await tester.pump();
      expect(look(tester), (1, 0));
      expect(find.byType(FavoritesSampleScreen), findsOneWidget);
    });
  });

  testWidgets('매장은 시안과 자리가 같다', (tester) async {
    // 시안의 세로 자리에서 상태바(54)를 뺀 값.
    await _show(tester, _open, size: const Size(375, 2600));
    expect(
      _box(tester, find.text('매장정보')),
      const Rect.fromLTWH(22, 481, 161.5, 44),
    );
    expect(
      _box(tester, find.text('찜')),
      const Rect.fromLTWH(191.5, 481, 161.5, 44),
    );
    expect(tester.getRect(_tab('시그니처')).top, 645);
    expect(tester.getRect(_tab('시그니처')).height, 44);
    expect(tester.getRect(_title('시그니처')).top, 711);
    final tiles = find.byType(PriceTile);
    expect(tester.getTopLeft(tiles.at(0)), const Offset(22, 759));
    expect(tester.getTopLeft(tiles.at(1)).dy, closeTo(759 + 143, 1));
    expect(tester.getTopLeft(tiles.at(2)).dy, closeTo(759 + 254, 1));
    expect(tester.getTopLeft(tiles.at(3)).dy, closeTo(759 + 397, 1));
    // 분류의 마지막 메뉴와 다음 제목 사이는 시안의 22 다.
    expect(tester.getRect(_title('에이드&주스')).top, closeTo(711 + 568, 1));
    // 일시품절 덮개는 높이 110 이고 글자는 가운데에 온다.
    final sold = tester.getRect(
      find
          .ancestor(
            of: find.text('일시품절').first,
            matching: find.byType(Container),
          )
          .first,
    );
    expect((sold.left, sold.width), (22, 331));
    expect(sold.height, closeTo(110, 1));
    expect(
      tester.getCenter(find.text('일시품절').first).dx,
      closeTo(sold.center.dx, 0.5),
    );
    expect(find.byType(BottomNav), findsNothing);
    expect(find.byType(AppFooter), findsOneWidget);
  });

  testWidgets('내리면 점포명과 장바구니만 있는 막대와 탭 줄이 고정되고 올리면 돌아온다', (tester) async {
    await _show(tester, _open);
    expect(_label('뒤로가기'), findsOneWidget);
    final tabs = tester.getRect(_tab('시그니처')).top;
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    final bar = tester.getRect(find.byType(TopNav));
    expect((bar.top, bar.height), (0, 54));
    expect(
      find.descendant(
        of: find.byType(TopNav),
        matching: find.text('힘이나는커피생활 무교점'),
      ),
      findsOneWidget,
    );
    // 사진 위의 둥근 버튼은 읽히지 않는다.
    expect(_label('뒤로가기'), findsOneWidget);
    expect(_label('장바구니, 4개'), findsOneWidget);
    expect(tester.getRect(_tab('시그니처')).top, 54 + 8);
    _scroll(tester).jumpTo(0);
    await tester.pumpAndSettle();
    expect(tester.getRect(_tab('시그니처')).top, tabs);
    expect(_picked(tester), '시그니처');
  });

  testWidgets('탭을 누르면 그 분류로 가고 지나가는 분류로 바뀌지 않는다', (tester) async {
    await _show(tester, _open);
    expect(_picked(tester), '시그니처');
    _scroll(tester).jumpTo(600);
    await tester.pumpAndSettle();
    await tester.tap(_tab('스무디'));
    await tester.pump();
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(_picked(tester), '스무디');
    }
    // 고정된 막대(54)와 탭 줄(60) 아래 14 에 제목이 온다.
    expect(tester.getRect(_title('스무디')).top, closeTo(54 + 60 + 14, 0.5));

    // 남은 메뉴가 적어 끝까지 못 가도 누른 탭이 유지되고, 다시 스크롤하면 바뀐다.
    await tester.tap(_tab('논커피'));
    await tester.pumpAndSettle();
    expect(_picked(tester), '논커피');
    expect(tester.getRect(_title('논커피')).top, closeTo(128, 0.5));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(_picked(tester), '에이드&주스');
  });

  testWidgets('이동하는 중에 다른 탭을 누르면 나중에 누른 분류로 간다', (tester) async {
    await _show(tester, _open);
    _scroll(tester).jumpTo(600);
    await tester.pumpAndSettle();
    await tester.tap(_tab('스무디'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(_tab('에이드&주스'));
    await tester.pumpAndSettle();
    expect(_picked(tester), '에이드&주스');
    expect(tester.getRect(_title('에이드&주스')).top, closeTo(128, 0.5));
  });

  testWidgets('남은 메뉴가 적어도 누른 탭을 유지한다', (tester) async {
    await _show(tester, _open, size: const Size(375, 1300));
    await tester.tap(_tab('논커피'));
    await tester.pumpAndSettle();
    // 맨 아래에 닿았지만 마지막 탭으로 바뀌지 않는다.
    expect(_scroll(tester).pixels, _scroll(tester).maxScrollExtent);
    expect(_picked(tester), '논커피');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 30));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -90));
    await tester.pumpAndSettle();
    expect(_picked(tester), '스무디&프라페');
  });

  testWidgets('스크롤하면 탭이 따라 바뀌고 가려진 탭은 보이게 옮긴다', (tester) async {
    await _show(tester, _open, size: const Size(320, 667));
    final seen = <String>[];
    void look() {
      final now = _picked(tester);
      if (seen.isEmpty || seen.last != now) seen.add(now);
    }

    final p = _scroll(tester);
    for (var at = 0.0; at < p.maxScrollExtent + 40; at += 40) {
      p.jumpTo(at.clamp(0, p.maxScrollExtent));
      await tester.pumpAndSettle();
      look();
    }
    final names = [for (final (name, _) in sampleCategories) name];
    expect(seen, names);
    final last = tester.getRect(_tab('스무디&프라페'));
    expect(last.right, lessThanOrEqualTo(320));
    seen.clear();
    for (var at = p.maxScrollExtent; at > -40; at -= 40) {
      p.jumpTo(at.clamp(0, p.maxScrollExtent));
      await tester.pumpAndSettle();
      look();
    }
    expect(seen.reversed.toList(), names);
    expect(tester.getRect(_tab('시그니처')).left, 22);
  });

  testWidgets('동작 줄이기면 분류로 바로 간다', (tester) async {
    await _show(tester, _open, still: true);
    _scroll(tester).jumpTo(600);
    await tester.pumpAndSettle();
    await tester.tap(_tab('논커피'));
    await tester.pump();
    expect(tester.getRect(_title('논커피')).top, closeTo(128, 0.5));
    await tester.pumpAndSettle();
  });

  testWidgets('사진을 넘기면 번호와 낭독이 바뀐다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, _open);
    expect(find.text('1 / 5'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 5'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('매장 사진')),
      isSemantics(
        label: '매장 사진',
        value: '5장 중 2번째',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('찜하면 별과 찜 수가 바뀌고 즐겨찾기 목록과 맞는다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, _home, size: const Size(375, 1800));
    await tester.tap(find.text('모퉁이커피 서촌점').last); // 찜한 점포가 아니다.
    await tester.pumpAndSettle();
    expect(find.byType(StoreSampleScreen), findsOneWidget);
    // 점포 카드의 이름과 찜 수 · 주문수로 열린다.
    expect(find.text('주문수 : 45'), findsOneWidget);
    expect(find.text('77'), findsOneWidget);
    AppIcon star() => tester.widget<AppIcon>(
      find.byWidgetPredicate((w) => w is AppIcon && w.name == 'fav_large'),
    );
    expect(star().color, AppColors.mark);

    await tester.tap(find.text('찜'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    expect(
      _scale(
        tester,
        find.ancestor(of: find.byWidget(star()), matching: find.byType(Bump)),
      ),
      greaterThan(1.1),
    );
    await tester.pumpAndSettle();
    expect(star().color, AppColors.primary);
    expect(find.text('78'), findsOneWidget);
    expect(
      tester.getSemantics(find.widgetWithText(Tappable, '찜').first),
      isSemantics(
        label: '찜',
        isButton: true,
        hasToggledState: true,
        isToggled: true,
      ),
    );

    await tester.tap(_label('뒤로가기'));
    await tester.pumpAndSettle();
    expect(find.text('78'), findsOneWidget);
    await tester.tap(_menu('찜'));
    await tester.pumpAndSettle();
    expect(find.text('검색 결과 6곳'), findsOneWidget);
    await tester.tap(find.text('모퉁이커피 서촌점'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('찜'));
    await tester.pumpAndSettle();
    expect(find.text('77'), findsOneWidget);
    await tester.tap(_label('뒤로가기'));
    await tester.pumpAndSettle();
    expect(find.text('검색 결과 5곳'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('일시품절은 읽히지만 눌리지 않고 다른 메뉴는 눌린다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, _open, size: const Size(375, 2600));
    final sold = find.ancestor(
      of: find.text('흑임자크림라떼'),
      matching: find.byType(Tappable),
    );
    expect(tester.widgetList<Tappable>(sold).map((t) => t.onTap), [null]);
    expect(
      tester.getSemantics(sold),
      isSemantics(
        label:
            '흑임자크림라떼\n고소한 흑임자 크림을 두껍게 올린 달콤하고 진한 라떼\n6,500원\n할인 전 7,000원\n일시품절',
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    expect(
      tester
          .widget<Tappable>(
            find
                .ancestor(
                  of: find.text('무교아인슈페너'),
                  matching: find.byType(Tappable),
                )
                .first,
          )
          .onTap,
      isNotNull,
    );
    handle.dispose();
  });

  testWidgets('뱃지의 높이와 너비가 시안과 같고 굵기는 모두 600 이다', (tester) async {
    await tester.runAsync(() async {
      final font = FontLoader(AppText.family);
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
        font.addFont(rootBundle.load('assets/fonts/Pretendard-$w.otf'));
      }
      await font.load();
    });
    await _show(tester, _open, size: const Size(375, 2600));
    for (final (name, width) in [('신메뉴', 47), ('HOT', 41), ('ICE', 35)]) {
      final size = tester.getSize(
        find
            .ancestor(
              of: find.text(name).first,
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(size.width, closeTo(width, 0.3), reason: name);
      expect(size.height, 20, reason: name);
      expect(
        tester.widget<Text>(find.text(name).first).style!.fontWeight,
        FontWeight.w600,
      );
    }
  });

  testWidgets('준비중이면 점포명 옆과 띠로 알리고 ← 와 장바구니를 누를 수 있다', (tester) async {
    await _show(tester, _open);
    expect(find.text('준비중'), findsNothing);
    expect(find.text(_band), findsNothing);

    await _show(tester, const SizedBox(), size: const Size(320, 667));
    appNav.push<void>(AppScreen.storeMain, args: _closed);
    await tester.pumpAndSettle();
    expect(find.text('준비중'), findsOneWidget);
    final band = tester.getRect(find.text(_band));
    final cart = tester.getRect(_label('장바구니, 4개'));
    final back = tester.getRect(_label('뒤로가기'));
    // 한 줄이면 띠는 시안과 같은 높이 79 다.
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text(_band),
                  matching: find.byType(Container),
                )
                .first,
          )
          .height,
      79,
    );
    expect(band.overlaps(cart), isFalse);
    expect(band.overlaps(back), isFalse);
    expect(cart.size, const Size(44, 44));
    // 메뉴는 준비중에도 누를 수 있다.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(
      tester.widget<PriceTile>(find.byType(PriceTile).first).onTap,
      isNotNull,
    );
    await tester.tap(_label('뒤로가기'));
    await tester.pumpAndSettle();
    expect(find.byType(StoreSampleScreen), findsNothing);
  });

  testWidgets('홈 · 검색하기 · 즐겨찾기에서 열고 돌아오면 자리와 검색이 그대로다', (tester) async {
    for (final (screen, type) in [
      (_home as Widget, HomeSampleScreen),
      (
        const SearchSampleScreen(place: _place, query: '아메리카노'),
        SearchSampleScreen,
      ),
      (
        const HomeSampleTabs(
          tab: SampleTab.favorites,
          place: _place,
          places: samplePlaces,
          query: '아메리카노',
        ),
        FavoritesSampleScreen,
      ),
    ]) {
      await _show(tester, screen, size: const Size(375, 667));
      await tester.drag(find.byType(StoreTile).first, const Offset(0, -150));
      await tester.pumpAndSettle();
      final tile = find.byType(StoreTile).first;
      final at = tester.getRect(tile);
      final store = tester.widget<StoreTile>(tile);
      final card = find.descendant(of: tile, matching: find.text(store.name));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      final before = tester.getRect(tile);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.byType(StoreSampleScreen), findsOneWidget);
      // 준비중 점포는 준비중으로 열린다.
      expect(find.text(_band), store.closed ? findsOneWidget : findsNothing);
      expect(find.text('주문수 : ${store.orders}'), findsOneWidget);
      await tester.tap(_label('뒤로가기'));
      await tester.pumpAndSettle();
      expect(find.byType(type), findsOneWidget);
      expect(tester.getRect(tile), before, reason: '$type $at');
      if (type != HomeSampleScreen) {
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          '아메리카노',
        );
      }
    }
    // 검색하기의 매장 묶음에서도 열린다.
    await _show(
      tester,
      const SearchSampleScreen(place: _place, query: '아메리카노'),
      size: const Size(375, 1600),
    );
    await tester.tap(find.byType(SearchTile).first);
    await tester.pumpAndSettle();
    expect(find.byType(StoreSampleScreen), findsOneWidget);
  });

  testWidgets('작은 폰에서 글자를 키워도 넘치지 않고 누르는 칸은 44 이상이다', (tester) async {
    for (final size in const [Size(320, 568), Size(402, 874)]) {
      for (final text in [1.0, 1.3, 2.0, 3.0]) {
        for (final screen in [_open, _closed]) {
          await _show(tester, screen, size: size, text: text);
          expect(tester.takeException(), isNull, reason: '$size $text');
          if (screen == _closed) {
            expect(
              tester.getRect(find.text(_band)).bottom,
              lessThanOrEqualTo(369),
              reason: '$size $text',
            );
          }
          for (final t in find.byType(Tappable).evaluate()) {
            expect(t.size!.height, greaterThanOrEqualTo(44));
            expect(t.size!.width, greaterThanOrEqualTo(44));
          }
          final p = _scroll(tester);
          for (var i = 0; i < 60 && p.pixels < p.maxScrollExtent; i++) {
            await tester.drag(
              find.byType(CustomScrollView),
              const Offset(0, -500),
            );
            await tester.pump(const Duration(milliseconds: 300));
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$size $text');
          expect(_picked(tester), '스무디&프라페');
        }
      }
    }
  });

  testWidgets('가이드 목록의 매장 묶음', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(375, 1700);
    addTearDown(tester.view.reset);
    runApp(const DesignApp());
    await tester.pumpAndSettle();
    for (final (name, band) in [
      ('매장(준비중)', findsOneWidget),
      ('매장', findsNothing),
    ]) {
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
      expect(find.byType(StoreSampleScreen), findsOneWidget);
      expect(find.text(_band), band);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(StoreSampleScreen), findsNothing);
    }
  });
}
