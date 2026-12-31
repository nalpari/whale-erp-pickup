import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/motion.dart';
import '../place_sheet.dart';
import '../sample_order.dart';
import '../sample_stores.dart';
import '../store_parts.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'my_page_screen.dart';
import 'orders_screen.dart';

/// 하단 메뉴의 자리와 순서가 같다.
enum SampleTab { home, favorites, orders, myPage }

/// 이동 기록을 비우고 홈을 연다(NAV-08 · NAV-09 · NAV-10).
void openHome() => _openTab(SampleTab.home);

/// 이동 기록을 비우고 주문내역을 연다. [placed] 는 방금 결제한 주문이다.
void openOrders([SampleOrder? placed]) =>
    _openTab(SampleTab.orders, [?placed, ...sampleOrders]);

/// 이동 기록을 비우고 마이페이지를 연다.
void openMyPage() => _openTab(SampleTab.myPage);

void _openTab(SampleTab tab, [List<SampleOrder>? orders]) => appNav.reset(
  AppScreen.search,
  args: BackScope(
    screen: AppScreen.search,
    child: HomeSampleTabs(
      tab: tab,
      place: samplePlace,
      saved: samplePlace,
      orders: orders,
    ),
  ),
);

/// 홈 · 즐겨찾기 · 주문내역 · 마이페이지를 하단 메뉴로 오간다. 다녀와도 검색어 · 정렬 · 스크롤 위치가 유지된다.
/// 가이드라서 뒤로가기는 어느 탭에서든 목록으로 간다. 실제 앱에서는 찜에서 홈으로 간다(NAV-14).
class HomeSampleTabs extends StatefulWidget {
  const HomeSampleTabs({
    super.key,
    this.tab = SampleTab.home,
    this.place,
    this.saved,
    this.stores = sampleStores,
    this.sheet,
    this.query = '',
    this.orders,
  });

  /// 먼저 여는 화면.
  final SampleTab tab;

  /// 기준 위치. 주소이거나 [currentPlace] 이고, 없으면 정한 적이 없는 상태다.
  final String? place;

  /// 저장한 주소. 없으면 저장한 적이 없는 상태다.
  final String? saved;
  final List<SampleStore> stores;
  final HomeSheet? sheet;

  /// 즐겨찾기의 검색어.
  final String query;

  /// 주문내역의 주문. 없으면 [sampleOrders] 다.
  final List<SampleOrder>? orders;

  @override
  State<HomeSampleTabs> createState() => _HomeSampleTabsState();
}

class _HomeSampleTabsState extends State<HomeSampleTabs> {
  late final _book = PlaceBook(widget.place, widget.saved);
  late int _tab = widget.tab.index;

  /// 바로 전 탭.
  late int _from = _tab;

  /// 움직이는 값(탭의 자리)의 마지막 값. 도중에 다른 탭을 누르면 이 값으로 보이던 탭을 찾는다.
  late double _at = _tab.toDouble();

  /// [at] 에서 보이는 탭. 전 탭과 새 탭 가운데 가까운 쪽이다.
  int _shownAt(double at) =>
      (at - _from).abs() < (at - _tab).abs() ? _from : _tab;

  @override
  void dispose() {
    _book.dispose();
    super.dispose();
  }

  void _open(int tab) {
    if (tab == _tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      // 움직이는 도중이면 지금 보이는 탭에서 이어 간다. 바로 전 탭(_tab)을 쓰면
      // 아직 보이지 않던 탭으로 바뀌며 본문이 잠깐 사라진다.
      _from = _shownAt(_at);
      _tab = tab;
    });
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Column(
      children: [
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true, // 하단 메뉴가 쓴다.
            child: _screens(),
          ),
        ),
        // 키보드가 뜨면 하단 메뉴를 숨긴다. 키보드 자리는 화면이 비운다.
        if (MediaQuery.viewInsetsOf(context).bottom == 0)
          SampleNav(index: _tab, onTab: _open),
      ],
    ),
  );

  /// 앞의 화면이 사라지고 새 화면이 누른 탭 쪽에서 조금 밀려 들어오며 나타난다.
  /// 값 하나(탭의 자리)로 움직여 도중에 다시 눌러도 보이던 데서 되돌아간다.
  /// 떨어진 탭으로 갈 때 사이의 화면은 보이지 않는다.
  Widget _screens() => TweenAnimationBuilder<double>(
    tween: Tween(end: _tab.toDouble()),
    duration: AppMotion.move(context, AppMotion.menu),
    curve: AppMotion.curve,
    builder: (_, at, _) {
      _at = at;
      final shown = _shownAt(at);
      final span = (_tab - _from).abs();
      // 제자리면 0, 바뀌는 순간이면 ±1.
      final away = span == 0 ? 0.0 : ((at - shown) * 2 / span).clamp(-1.0, 1.0);
      return Opacity(
        opacity: 1 - away.abs(),
        child: Transform.translate(
          offset: Offset(-away * AppMotion.tabShift, 0),
          child: IndexedStack(
            index: shown,
            sizing: StackFit.expand,
            children: [
              HomeSampleScreen(
                book: _book,
                stores: widget.stores,
                sheet: widget.sheet,
              ),
              FavoritesSampleScreen(book: _book, query: widget.query),
              OrdersSampleScreen(orders: widget.orders),
              const MyPageSampleScreen(),
            ],
          ),
        ),
      );
    },
  );
}
