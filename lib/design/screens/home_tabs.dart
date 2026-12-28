import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/motion.dart';
import '../place_sheet.dart';
import '../sample_stores.dart';
import '../store_parts.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';

/// 이동 기록을 비우고 홈을 연다(NAV-08 · NAV-09).
void openHome() => appNav.reset(
  AppScreen.search,
  args: BackScope(
    screen: AppScreen.search,
    child: HomeSampleTabs(place: samplePlaces.first, places: samplePlaces),
  ),
);

/// 홈과 즐겨찾기를 하단 메뉴로 오간다. 다녀와도 검색어 · 정렬 · 스크롤 위치가 유지된다.
/// 가이드라서 뒤로가기는 어느 탭에서든 목록으로 간다. 실제 앱에서는 찜에서 홈으로 간다(NAV-14).
class HomeSampleTabs extends StatefulWidget {
  const HomeSampleTabs({
    super.key,
    this.favorites = false,
    this.place,
    this.places = const [],
    this.stores = sampleStores,
    this.sheet,
    this.query = '',
  });

  /// 즐겨찾기를 먼저 연다.
  final bool favorites;

  /// 기준 위치. 주소이거나 [currentPlace] 이고, 없으면 정한 적이 없는 상태다.
  final String? place;
  final List<String> places;
  final List<SampleStore> stores;
  final HomeSheet? sheet;

  /// 즐겨찾기의 검색어.
  final String query;

  @override
  State<HomeSampleTabs> createState() => _HomeSampleTabsState();
}

class _HomeSampleTabsState extends State<HomeSampleTabs> {
  late final _book = PlaceBook(widget.place, widget.places);
  late int _tab = widget.favorites ? 1 : 0;

  @override
  void dispose() {
    _book.dispose();
    super.dispose();
  }

  /// 주문내역과 마이페이지는 화면이 아직 없다.
  void _open(int tab) {
    if (tab > 1 || tab == _tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = tab);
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
  /// 값 하나(0 홈 · 1 찜)로 움직여 도중에 다시 눌러도 보이던 데서 되돌아간다.
  Widget _screens() => TweenAnimationBuilder<double>(
    tween: Tween(end: _tab.toDouble()),
    duration: AppMotion.move(context, AppMotion.menu),
    curve: AppMotion.curve,
    builder: (_, at, _) {
      final shown = at < 0.5 ? 0 : 1;
      final away = (at - shown) * 2; // 제자리면 0, 바뀌는 순간이면 ±1.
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
            ],
          ),
        ),
      );
    },
  );
}
