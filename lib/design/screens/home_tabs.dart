import 'package:flutter/material.dart';

import '../place_sheet.dart';
import '../sample_stores.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';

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
  Widget build(BuildContext context) => IndexedStack(
    index: _tab,
    sizing: StackFit.expand,
    children: [
      HomeSampleScreen(
        book: _book,
        stores: widget.stores,
        sheet: widget.sheet,
        onTab: _open,
      ),
      FavoritesSampleScreen(book: _book, query: widget.query, onTab: _open),
    ],
  );
}
