import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/design_app.dart';
import 'package:pickup/design/place_sheet.dart';
import 'package:pickup/design/sample_stores.dart';
import 'package:pickup/design/screens/address_screen.dart';
import 'package:pickup/design/screens/favorites_screen.dart';
import 'package:pickup/design/screens/home_screen.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/design/screens/my_page_screen.dart';
import 'package:pickup/design/screens/orders_screen.dart';
import 'package:pickup/design/screens/search_screen.dart';
import 'package:pickup/design/store_parts.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/widgets/app_icon.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/bottom_nav.dart';
import 'package:pickup/widgets/layer_sheet.dart';
import 'package:pickup/widgets/motion.dart';
import 'package:pickup/widgets/product_tiles.dart';

const _place = '서울 서대문구 연세로5다길 22';
const _search = SearchSampleScreen(place: _place, query: '아메리카노');
const _favorites = HomeSampleTabs(
  tab: SampleTab.favorites,
  place: _place,
  places: samplePlaces,
  query: '아메리카노',
);
const _address = AddressSampleScreen(query: '판교역로 146');

Future<void> _show(
  WidgetTester tester,
  Widget home, {
  Size size = const Size(375, 1600),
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

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await tester.pumpAndSettle();
}

/// 검색어를 넣고 키보드의 [검색]을 누른다.
Future<void> _find(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

List<String> _stores(WidgetTester tester) => [
  for (final t in tester.widgetList<StoreTile>(find.byType(StoreTile))) t.name,
];

/// 옆으로 넘기는 카드의 점포명.
List<String> _cards(WidgetTester tester) => [
  for (final t in tester.widgetList<SearchTile>(find.byType(SearchTile)))
    t.name.toPlainText(),
];

/// 파란색으로 강조한 글자.
Set<String> _marked(WidgetTester tester, Finder within) {
  final out = <String>{};
  for (final text in tester.widgetList<RichText>(
    find.descendant(of: within, matching: find.byType(RichText)),
  )) {
    final run = StringBuffer();
    void walk(InlineSpan span, Color? color) {
      if (span is! TextSpan) return;
      final c = span.style?.color ?? color;
      if (c == AppColors.primary && span.text != '\u2060') {
        run.write(span.text ?? '');
      }
      for (final s in span.children ?? const <InlineSpan>[]) {
        walk(s, c);
      }
    }

    walk(text.text, null);
    if (run.isNotEmpty) out.add('$run');
  }
  return out;
}

Rect _box(WidgetTester tester, Finder of) => tester.getRect(
  find.ancestor(of: of, matching: find.byType(Tappable)).first,
);

void main() {
  setUp(() => appNav.builder = (_, args) => args! as Widget);

  group('시안과 자리가 같다', () {
    // 시안의 세로 자리에서 상태바(54)를 뺀 값.
    testWidgets('주소검색', (tester) async {
      await _show(tester, _address);
      expect(
        tester.getRect(find.byType(SearchLook)),
        const Rect.fromLTWH(22, 77, 331, 52),
      );
      final count = tester.getRect(find.byType(ResultCount));
      expect((count.top, count.bottom), (189, 224));
      final first = _box(tester, find.text('현대백화점 판교점'));
      expect((first.top, first.height), (224, 77));
      final last = _box(tester, find.text('현대백화점 판교점 6관'));
      expect((last.top, last.height), (609, 76));
      // X 는 오른쪽 여백 24 에 맞고 ← 와 장바구니는 없다.
      final close = tester.getRect(find.bySemanticsLabel('닫기'));
      expect(close.center.dx + 16, 375 - 24);
      expect(find.bySemanticsLabel('뒤로가기'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('장바구니')), findsNothing);
    });

    testWidgets('검색하기', (tester) async {
      await _show(tester, _search);
      expect(
        tester.getRect(find.byType(SearchLook)),
        const Rect.fromLTWH(22, 77, 331, 52),
      );
      expect(_box(tester, find.text('영업중')).top, 147);
      final cards = find.byType(SearchTile);
      expect(tester.getRect(cards.at(0)).topLeft, const Offset(22, 307));
      expect(tester.getRect(cards.at(1)).left, 22 + 139);
      expect(tester.getRect(find.text('이 메뉴를 파는 매장')).top, 503);
      final stores = find.byType(StoreTile);
      expect(tester.getRect(stores.at(0)).top, closeTo(555, 0.5));
      expect(tester.getRect(stores.at(1)).top, closeTo(668, 1));
      expect(find.bySemanticsLabel(RegExp('장바구니')), findsNothing);
    });

    testWidgets('즐겨찾기', (tester) async {
      await _show(tester, _favorites);
      final count = tester.getRect(find.byType(ResultCount));
      expect((count.top, count.bottom), (259, 294));
      final stores = find.byType(StoreTile);
      expect(tester.getRect(stores.at(0)).top, 316);
      expect(tester.getRect(stores.at(1)).top, 451);
      // 글자는 사진 아래 8 에 있다.
      expect(tester.getRect(find.text('찜 삭제').first).top, 316 + 84 + 8);
      expect(find.bySemanticsLabel('뒤로가기'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('장바구니')), findsNothing);
    });
  });

  group('주소검색', () {
    testWidgets('검색 전에는 예시를, 없으면 없다고 보인다', (tester) async {
      await _show(tester, const AddressSampleScreen());
      expect(find.text('도로명 + 건물번호'), findsOneWidget);
      expect(find.text('지역명 + 번지'), findsOneWidget);
      expect(find.text('지역명 + 건물명'), findsOneWidget);
      // 예시에 적힌 검색어는 모두 결과가 있다.
      for (final (query, count) in [
        ('판교역로146번길 20', 1),
        ('백현동 541', 1),
        ('판교 현대백화점', 6),
      ]) {
        expect(find.textContaining(query), findsOneWidget);
        await _find(tester, query);
        expect(find.text('검색 결과 $count건'), findsOneWidget, reason: query);
        await tester.enterText(find.byType(TextField), '');
        await tester.pumpAndSettle();
        expect(find.text('검색 예시'), findsOneWidget);
      }
      await _find(tester, '없는 주소');
      expect(find.text('검색결과가 없습니다.'), findsOneWidget);
      expect(find.text('검색 결과 0건'), findsOneWidget);
    });

    testWidgets('글자가 있거나 입력 중이면 테두리를 강조한다', (tester) async {
      await _show(tester, const AddressSampleScreen());
      bool strong() =>
          tester.widget<SearchLook>(find.byType(SearchLook)).strong;
      expect(strong(), isTrue); // 열리면 바로 입력할 수 있다.
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(strong(), isFalse);
      await _find(tester, '판교');
      expect(FocusManager.instance.primaryFocus is FocusScopeNode, isTrue);
      expect(strong(), isTrue);
    });

    testWidgets('홈에서 결과를 누르면 기준 위치가 되고 주소가 하나 늘어난다', (tester) async {
      await _show(
        tester,
        const HomeSampleTabs(place: _place, places: samplePlaces),
      );
      Future<void> pick(String from, String name) async {
        await _tap(tester, from);
        await _tap(tester, '주소 검색');
        await _find(tester, '판교');
        await _tap(tester, name);
        expect(find.byType(AddressSampleScreen), findsNothing);
      }

      const second = '경기 성남시 분당구 판교역로146번길 21';
      await pick(_place, '현대백화점 판교점 2관');
      expect(find.text(second), findsOneWidget);
      Future<int> saved() async {
        await tester.tap(
          find.descendant(
            of: find.byType(HomeSampleScreen),
            matching: find.textContaining('경기'),
          ),
        );
        await tester.pumpAndSettle();
        final rows = find.descendant(
          of: find.byType(LayerSheet),
          matching: find.textContaining(RegExp('^(서울|경기) ')),
        );
        final count = rows.evaluate().length;
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        return count;
      }

      expect(await saved(), 5);

      // 5개가 차면 새 주소로는 아무것도 바꾸지 않는다.
      await pick(second, '현대백화점 판교점 3관');
      expect(find.text(second), findsOneWidget);
      expect(await saved(), 5);

      // 이미 있는 주소는 띄어쓰기가 달라도 하나만 있고 기준 위치가 된다.
      await pick(second, '현대백화점 판교점');
      expect(find.text(samplePlaces[1]), findsOneWidget);
      expect(await saved(), 5);
    });

    testWidgets('아래에서 올라오고 X 와 뒤로가기로 닫히면 위치는 그대로다', (tester) async {
      await _show(
        tester,
        const HomeSampleTabs(place: _place, places: samplePlaces),
      );
      for (final close in <Future<void> Function()>[
        () => _close(tester, '닫기'),
        () => tester.binding.handlePopRoute(),
      ]) {
        await _tap(tester, _place);
        await tester.tap(find.text('주소 검색'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final rect = tester.getRect(find.byType(AddressSampleScreen));
        expect((rect.left, rect.top > 0), (0, true));
        await tester.pumpAndSettle();
        await close();
        await tester.pumpAndSettle();
        expect(find.byType(AddressSampleScreen), findsNothing);
        expect(find.text(_place), findsOneWidget);
      }
    });
  });

  group('검색하기', () {
    testWidgets('두 묶음과 개수가 보이고 맞은 글자를 강조한다', (tester) async {
      await _show(tester, _search);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(_cards(tester), ['아메리카노 신촌점', '아메리카노 상암점', '아메리카노 판교점']);
      expect(_stores(tester), hasLength(8));
      expect(_marked(tester, find.byType(SearchTile).first), {'아메리카노'});
      // 메뉴는 이름만 강조하고, 점포명도 맞으면 강조한다.
      expect(_marked(tester, find.byType(StoreTile).at(1)), {'아메리카노'});
      expect(find.text('더블샷 아메리카노 3,500원'), findsOneWidget);
      expect(
        tester
            .widgetList<StoreTile>(find.byType(StoreTile))
            .last
            .markedName!
            .toPlainText(),
        '아메리카노 신촌점',
      );
      // 준비중은 두 묶음 모두 사진 위에 보인다.
      expect(find.text('준비중'), findsNWidgets(3));
      for (final t in tester.widgetList<Text>(find.text('준비중'))) {
        expect(t.style!.fontWeight, FontWeight.w600);
      }
    });

    testWidgets('정렬 · 영업중 · 초기화가 두 묶음에 함께 적용된다', (tester) async {
      await _show(tester, _search);
      await _tap(tester, '가까운 순');
      await _tap(tester, '인기순');
      expect(find.text('인기순'), findsOneWidget);
      expect(_stores(tester).take(2), ['하루한잔 충정로점', '달빛로스터스 광화문점']);

      await _tap(tester, '영업중');
      expect(_cards(tester), ['아메리카노 신촌점', '아메리카노 상암점']);
      expect(_stores(tester), hasLength(6));

      await _tap(tester, '초기화');
      expect(find.text('가까운 순'), findsOneWidget);
      expect(_stores(tester).first, '힘이나는커피생활 무교점');
      expect(_stores(tester), hasLength(8));
      expect(find.text('아메리카노'), findsOneWidget); // 검색어는 그대로다.
    });

    testWidgets('한 묶음만 없으면 그 묶음을 숨기고 모두 없으면 문구를 보인다', (tester) async {
      await _show(tester, _search);
      await _find(tester, '레몬티');
      expect(find.text('매장'), findsNothing);
      expect(_stores(tester), ['초록찻집 을지로점']);

      await _find(tester, '판교점');
      expect(find.text('이 메뉴를 파는 매장'), findsNothing);
      expect(_cards(tester), ['아메리카노 판교점']);
      await _tap(tester, '영업중');
      expect(find.text('영업중인 매장이 없습니다.'), findsOneWidget);

      await _find(tester, '없는 메뉴');
      expect(find.text('검색결과가 없습니다.'), findsOneWidget);
    });

    testWidgets('검색 전에는 결과가 없고 모두 지우면 검색 전으로 돌아간다', (tester) async {
      await _show(tester, const SearchSampleScreen(place: _place));
      expect(find.text('매장명이나 메뉴 이름으로 찾습니다.'), findsOneWidget);
      expect(find.byType(SectionTitle), findsNothing);
      // 입력만 하면 찾지 않고 돋보기를 누르면 찾는다.
      await tester.enterText(find.byType(TextField), '라떼');
      await tester.pumpAndSettle();
      expect(find.byType(SectionTitle), findsNothing);
      await _close(tester, '검색');
      expect(find.byType(SectionTitle), findsNWidgets(2));
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(find.byType(SectionTitle), findsNothing);
    });

    testWidgets('위치가 없으면 인기순과 동 주소이고 거리로 제한하지 않는다', (tester) async {
      await _show(tester, const SearchSampleScreen(query: '아메리카노'));
      expect(find.text('인기순'), findsOneWidget);
      expect(_stores(tester), hasLength(10));
      expect(find.textContaining('도보'), findsNothing);
      await _tap(tester, '인기순');
      await _tap(tester, '가까운 순');
      await _tap(tester, '현재 위치 사용');
      expect(find.text('가까운 순'), findsOneWidget);
      expect(_stores(tester), hasLength(8));
    });

    testWidgets('카드를 넘기면 가려진 카드가 진해진다', (tester) async {
      await _show(tester, _search);
      double opacity(int i) => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.byType(SearchTile).at(i),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect((opacity(0), opacity(1), opacity(2)), (1, 1, 0.4));
      await tester.fling(
        find.byType(SearchTile).at(1),
        const Offset(-80, 0),
        600,
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(SearchTile).at(1)).left, 22);
      expect((opacity(0), opacity(1), opacity(2)), (0.4, 1, 1));
    });
  });

  group('즐겨찾기', () {
    testWidgets('메뉴 두 개를 보이고 찜 삭제는 바로 제외된다', (tester) async {
      await _show(tester, _favorites);
      expect(find.text('검색 결과 4곳'), findsOneWidget);
      expect(find.text('카페라떼, 더블샷 아메리카노'), findsOneWidget);
      await _close(tester, '고래커피 시청점 찜 삭제');
      expect(find.text('검색 결과 3곳'), findsOneWidget);
      expect(_stores(tester), isNot(contains('고래커피 시청점')));
      expect(find.byType(LayerSheet), findsNothing);

      for (final name in _stores(tester)) {
        await _close(tester, '$name 찜 삭제');
      }
      expect(find.text('검색결과가 없습니다.'), findsOneWidget);
      await _tap(tester, '초기화');
      await _close(tester, '구름라떼 신촌점 찜 삭제');
      expect(find.text('즐겨찾는 매장이 없습니다.'), findsOneWidget);
      expect(find.text('매장 화면의 찜으로 즐겨찾기에 추가합니다'), findsOneWidget);
    });

    testWidgets('정렬 세 가지와 초기화', (tester) async {
      await _show(tester, _favorites);
      expect(_stores(tester).first, '힘이나는커피생활 무교점');
      await _tap(tester, '가까운 순');
      await _tap(tester, '최근 찜한 순');
      expect(_stores(tester).first, '달빛로스터스 광화문점');
      await _tap(tester, '최근 찜한 순');
      await _tap(tester, '가나다 순');
      expect(_stores(tester), [
        '고래커피 시청점',
        '달빛로스터스 광화문점',
        '초록찻집 을지로점',
        '힘이나는커피생활 무교점',
      ]);
      await _tap(tester, '영업중');
      expect(find.text('검색 결과 3곳'), findsOneWidget);

      await _tap(tester, '초기화');
      expect(find.text('검색 결과 5곳'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(find.text('가까운 순'), findsOneWidget);
    });

    testWidgets('입력하는 대로 걸러지고 없으면 이유에 맞는 문구를 보인다', (tester) async {
      await _show(tester, _favorites);
      await tester.enterText(find.byType(TextField), '무교점');
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
      await _tap(tester, '영업중');
      expect(find.text('영업중인 매장이 없습니다.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '없는 매장');
      await tester.pumpAndSettle();
      expect(find.text('검색결과가 없습니다.'), findsOneWidget);
    });

    testWidgets('위치가 없으면 최근 찜한 순이고 가까운 순은 위치부터 묻는다', (tester) async {
      await _show(tester, const HomeSampleTabs(tab: SampleTab.favorites));
      expect(find.text('최근 찜한 순'), findsOneWidget);
      expect(find.text('중구 무교동'), findsOneWidget);
      await _tap(tester, '최근 찜한 순');
      await _tap(tester, '가까운 순');
      expect(find.text('위치 설정'), findsOneWidget);
    });
  });

  testWidgets('홈의 검색칸과 하단 메뉴로 이어진다', (tester) async {
    await _show(
      tester,
      const HomeSampleTabs(place: _place, places: samplePlaces),
    );
    int menu() => tester.widget<BottomNav>(find.byType(BottomNav)).index;

    await _tap(tester, '매장명, 메뉴검색');
    expect(find.byType(SearchSampleScreen), findsOneWidget);
    expect(menu(), 0);
    await _tap(tester, '찜'); // 검색하기의 하단 메뉴는 주문내역과 마이페이지만 이동한다.
    expect(find.byType(SearchSampleScreen), findsOneWidget);
    await _close(tester, '뒤로가기');
    expect(find.byType(HomeSampleScreen), findsOneWidget);

    await _tap(tester, '찜');
    expect(find.byType(FavoritesSampleScreen), findsOneWidget);
    expect(find.byType(HomeSampleScreen), findsNothing);
    expect(menu(), 1);
    await _tap(tester, '마이페이지');
    expect(find.byType(MyPageSampleScreen), findsOneWidget);
    expect(find.byType(FavoritesSampleScreen), findsNothing);
    expect(menu(), 3);
    await _tap(tester, '주문내역');
    expect(find.byType(OrdersSampleScreen), findsOneWidget);
    expect(find.byType(FavoritesSampleScreen), findsNothing);
    expect(menu(), 2);
    await _tap(tester, '홈');
    expect(find.byType(HomeSampleScreen), findsOneWidget);
    expect(menu(), 0);

    // 검색하기의 하단 메뉴에서도 주문내역으로 간다.
    await _tap(tester, '매장명, 메뉴검색');
    await _tap(tester, '주문내역');
    expect(find.byType(SearchSampleScreen), findsNothing);
    expect(find.byType(OrdersSampleScreen), findsOneWidget);
  });

  testWidgets('가이드 목록의 세 줄은 결과가 있는 상태로 열리고 뒤로가기로 닫힌다', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(375, 1400);
    addTearDown(tester.view.reset);
    runApp(const DesignApp());
    await tester.pumpAndSettle();
    for (final (name, type, result) in [
      ('주소검색', AddressSampleScreen, '검색 결과 6건'),
      ('검색하기', SearchSampleScreen, '이 메뉴를 파는 매장'),
      ('즐겨찾기', FavoritesSampleScreen, '검색 결과 4곳'),
    ]) {
      await _tap(tester, name);
      expect(find.byType(type), findsOneWidget);
      expect(find.text(result), findsOneWidget);
      if (type == AddressSampleScreen) {
        // 돌아갈 홈이 없어도 결과를 누르면 닫힌다.
        await _tap(tester, '현대백화점 판교점');
      } else {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      expect(find.byType(type), findsNothing);
    }
  });

  testWidgets('키보드가 뜨면 하단 메뉴를 숨기고 마지막 결과까지 볼 수 있다', (tester) async {
    for (final (screen, last) in [
      (_address as Widget, find.text('경기 성남시 분당구 판교역로146번길 25')),
      (_search, find.byType(StoreTile).last),
      (_favorites, find.byType(StoreTile).last),
    ]) {
      tester.view.viewInsets = FakeViewPadding.zero;
      await _show(tester, screen, size: const Size(375, 667));
      await tester.showKeyboard(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(find.byType(BottomNav), findsNothing);
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(tester.getRect(last).bottom, lessThanOrEqualTo(367));
    }
  });

  testWidgets('스크롤해도 위아래는 고정되고 조건을 바꾸면 맨 위로 간다', (tester) async {
    await _show(tester, _favorites, size: const Size(375, 667));
    final title = tester.getRect(find.text('즐겨찾기'));
    final nav = tester.getRect(find.byType(BottomNav));
    final top = tester.getRect(find.byType(SearchLook)).top;
    await tester.drag(find.byType(StoreTile).first, const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(SearchLook)).top, lessThan(top));
    expect(tester.getRect(find.text('즐겨찾기')), title);
    expect(tester.getRect(find.byType(BottomNav)), nav);
    await _tap(tester, '영업중');
    expect(tester.getRect(find.byType(SearchLook)).top, top);
  });

  testWidgets('작은 폰에서 글자를 키워도 넘치지 않는다', (tester) async {
    for (final text in [1.0, 1.3, 2.0, 3.0]) {
      for (final screen in [
        _address,
        const AddressSampleScreen(),
        _search,
        _favorites,
      ]) {
        await _show(tester, screen, size: const Size(320, 568), text: text);
        expect(tester.takeException(), isNull, reason: '$screen $text');
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -9000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$screen $text');
      }
    }
  });

  testWidgets('글자를 키우면 찜 삭제도 사진 너비까지 커진다', (tester) async {
    await _show(tester, _favorites);
    final small = tester.getRect(find.text('찜 삭제').first);
    await _show(tester, _favorites, text: 2);
    final large = tester.getRect(find.text('찜 삭제').first);
    expect(large.height, greaterThan(small.height * 1.4));
  });

  testWidgets('세 화면의 필터 세 칸은 정렬 이름 · 화면 · 글자 크기와 관계없이 서로 같다', (tester) async {
    const home = HomeSampleTabs(place: _place, places: samplePlaces);
    for (final (screen, sorts) in [
      (home, ['주문많은 순', '찜 많은 순']),
      (_search, ['인기순']),
      (_favorites, ['최근 찜한 순', '가나다 순']),
    ]) {
      for (final (width, text) in [
        (375.0, 1.0),
        (402.0, 1.0),
        (320.0, 1.0),
        (375.0, 1.3),
        (320.0, 1.3),
        (320.0, 2.0),
        (320.0, 3.0),
      ]) {
        await _show(tester, screen, size: Size(width, 2400), text: text);
        List<Rect> cells(String sort) => [
          for (final t in [sort, '영업중', '초기화'])
            _box(
              tester,
              find.descendant(
                of: find.byType(FilterBar),
                matching: find.text(t),
              ),
            ),
        ];
        final first = cells('가까운 순');
        var now = '가까운 순';
        for (final sort in ['가까운 순', ...sorts]) {
          final reason = '$sort, $width, $text';
          if (sort != now) {
            await _tap(tester, now);
            await _tap(tester, sort);
            now = sort;
          }
          final row = cells(sort);
          for (final (i, cell) in row.indexed) {
            expect(cell.width, closeTo(row[0].width, 0.01), reason: reason);
            expect(cell.height, closeTo(row[0].height, 0.01), reason: reason);
            expect(cell.width, closeTo(first[i].width, 0.01), reason: reason);
          }
          expect(row.first.left, 22);
          expect(row.last.right, closeTo(width - 22, 0.01));
          if (text == 1) {
            expect(row[0].width, closeTo((width - 56) / 3, 0.01));
            expect(row[0].height, 52, reason: reason);
            expect(row[1].left - row[0].right, closeTo(6, 0.01));
            expect(row[2].left - row[1].right, closeTo(6, 0.01));
            // 시안 너비부터는 이름이 한 줄이다.
            if (width >= 375) {
              final name = find.descendant(
                of: find.byType(FilterBar),
                matching: find.text(sort),
              );
              expect(tester.getSize(name).height, 21, reason: reason);
            }
          }
          // 글은 칸 안에 있다.
          for (final (i, t) in [sort, '영업중', '초기화'].indexed) {
            final name = tester.getRect(
              find.descendant(
                of: find.byType(FilterBar),
                matching: find.text(t),
              ),
            );
            expect(row[i].contains(name.topLeft), isTrue, reason: reason);
            expect(name.right <= row[i].right, isTrue, reason: reason);
            expect(name.bottom <= row[i].bottom, isTrue, reason: reason);
            expect(name.center.dy, closeTo(row[i].center.dy, 0.6));
          }
          expect(tester.takeException(), isNull, reason: reason);
        }
      }
    }
  });

  testWidgets('하단 메뉴 글자 아래 여백은 시안 값과 안전 영역 가운데 큰 쪽이다', (tester) async {
    // 글자 줄 높이에 든 아래 여백.
    const trim = 4;
    for (final (safe, gap) in [(0.0, 13.0), (10.0, 13.0), (34.0, 34.0)]) {
      for (final screen in [
        const HomeSampleTabs(place: _place, places: samplePlaces),
        _search,
        _favorites,
      ]) {
        for (final text in [1.0, 3.0]) {
          addTearDown(tester.view.reset);
          tester.view.padding = FakeViewPadding(bottom: safe);
          await _show(tester, screen, size: const Size(320, 800), text: text);
          expect(tester.takeException(), isNull);
          final nav = tester.getRect(find.byType(BottomNav));
          expect(nav.bottom, 800);
          final label = find.descendant(
            of: find.byType(BottomNav),
            matching: find.text('홈'),
          );
          final cell = _box(tester, label);
          expect(cell.height, greaterThanOrEqualTo(44));
          expect(cell.bottom, 800);
          final icon = tester.getRect(
            find
                .descendant(
                  of: find.byType(BottomNav),
                  matching: find.byType(AppIcon),
                )
                .first,
          );
          // 선과 아이콘 사이, 아이콘과 글자 사이는 그대로다.
          expect(icon.top - nav.top, 10);
          final words = tester.getRect(label);
          expect(words.top, icon.bottom);
          expect(800 - words.bottom + trim, gap, reason: '$safe $text');
        }
      }
    }
  });

  testWidgets('화면 읽기에 이름 · 개수가 전달되고 누르는 칸은 44 이상이다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, _favorites);
    expect(
      tester.getSemantics(find.bySemanticsLabel('힘이나는커피생활 무교점 찜 삭제')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('검색 결과 4곳')),
      isSemantics(isHeader: true, isLiveRegion: true),
    );
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await _show(tester, _search);
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('파는 매장\n8곳'))),
      isSemantics(isHeader: true, isLiveRegion: true),
    );
    expect(find.bySemanticsLabel('뒤로가기'), findsOneWidget);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));

    await _show(tester, _address);
    expect(
      tester.getSemantics(find.bySemanticsLabel('검색 결과 6건')),
      isSemantics(isLiveRegion: true),
    );
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    handle.dispose();
  });

  test('저장한 주소는 최대 5개이고 같은 주소는 하나만 있다', () {
    final book = PlaceBook(null, samplePlaces);
    expect(book.add('경기 성남시 분당구 판교역로146번길 20'), isTrue);
    expect((book.saved.length, book.current), (4, samplePlaces[1]));
    expect(book.add('서울 중구 세종대로 110'), isTrue);
    expect((book.saved.length, book.current), (5, '서울 중구 세종대로 110'));
    expect(book.add('경기 성남시 분당구 판교역로146번길 21'), isFalse);
    expect((book.saved.length, book.current), (5, '서울 중구 세종대로 110'));
  });
}
