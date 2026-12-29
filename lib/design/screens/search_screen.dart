import 'package:flutter/material.dart';

import '../../home/list_parts.dart' show highlight;
import '../../navigation/app_nav.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/format.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/top_nav.dart';
import '../drink.dart';
import '../place_sheet.dart';
import '../sample_stores.dart';
import '../store_filter.dart';
import '../store_parts.dart';
import 'store_screen.dart';
import 'home_tabs.dart';

enum SearchSort {
  near('가까운 순'),
  popular('인기순');

  const SearchSort(this.label);

  final String label;
}

/// 검색하기(Figma 14:2780). 동작과 문구는 명세(F-STRSCH)를 따른다.
class SearchSampleScreen extends StatefulWidget {
  const SearchSampleScreen({super.key, this.book, this.place, this.query = ''});

  /// 홈에서 열면 홈의 기준 위치를 함께 쓴다. 없으면 [place] 로 새로 만든다.
  final PlaceBook? book;
  final String? place;

  /// 있으면 결과가 보이는 상태로 연다.
  final String query;

  @override
  State<SearchSampleScreen> createState() => _SearchSampleScreenState();
}

class _SearchSampleScreenState extends State<SearchSampleScreen>
    with StoreFilter<SearchSampleScreen, SearchSort> {
  /// 이보다 먼 점포는 메뉴로 찾지 않는다.
  static const _menuRange = 5000;

  late final _input = TextEditingController(text: widget.query);

  /// 찾은 검색어. 입력 중인 글자와 다를 수 있다.
  late String _query = widget.query;

  @override
  late final PlaceBook book =
      widget.book ?? PlaceBook(widget.place, samplePlaces);

  @override
  Map<SearchSort, String> get sorts => {
    for (final s in SearchSort.values) s: s.label,
  };

  @override
  SearchSort get near => SearchSort.near;

  @override
  SearchSort get unplaced => SearchSort.popular;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  List<SampleStore> _sorted(List<SampleStore> stores) =>
      sortStores(onlyOpen(stores), switch (sort) {
        SearchSort.near => [byNear],
        SearchSort.popular => [byOrders, byFavorites, byName],
      });

  /// 검색어와 이름이 같은 메뉴, 없으면 맞은 메뉴 가운데 먼저 보이는 것.
  SampleMenu? _menu(SampleStore store) {
    final found = store.menus.where((m) => hasText(m.name, _query));
    final same = found.where(
      (m) => m.name.toLowerCase() == _query.toLowerCase(),
    );
    return same.firstOrNull ?? found.firstOrNull;
  }

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: TopNav(title: '검색하기', onBack: appNav.back),
    controller: scroll,
    sections: [
      StoreSection(
        top: false,
        children: [
          SearchInput(
            controller: _input,
            label: '매장 · 메뉴 검색어',
            hint: '매장명이나 메뉴 이름으로 찾습니다.',
            autofocus: widget.query.isEmpty,
            onSearch: () => change(() => _query = _input.text.trim()),
            // 모두 지우면 찾기 전으로 돌아간다.
            onChanged: (text) {
              if (text.isEmpty) change(() => _query = '');
            },
          ),
          const SizedBox(height: 18),
          filterBar(),
        ],
      ),
      if (_query.isNotEmpty) ..._results(),
    ],
    // 하위 화면에서 하단 메뉴를 보일지는 아직 정하지 않았다(PL-NAVBCK 미정 질문).
    // 주문내역과 마이페이지만 이동한다.
    nav: SampleNav(
      index: 0,
      onTab: (tab) {
        if (tab == SampleTab.orders.index) openOrders();
        if (tab == SampleTab.myPage.index) openMyPage();
      },
    ),
  );

  List<Widget> _results() {
    final named = [
      for (final s in searchStores)
        if (hasText(s.name, _query)) s,
    ];
    final selling = [
      for (final s in searchStores)
        if (_menu(s) != null &&
            (book.current == null || s.meters <= _menuRange))
          s,
    ];
    final stores = _sorted(named);
    final sellers = _sorted(selling);
    if (stores.isEmpty && sellers.isEmpty) {
      return [
        StoreSection(
          border: false,
          bottom: 0,
          children: [
            EmptyStores(
              named.isEmpty && selling.isEmpty
                  ? EmptyStores.none
                  : EmptyStores.closed,
            ),
          ],
        ),
      ];
    }
    return [
      if (stores.isNotEmpty)
        StoreSection(
          side: 0,
          bottom: 25, // 카드의 줄 높이가 시안보다 3 길다.
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
              child: SectionTitle('매장', count: stores.length),
            ),
            const SizedBox(height: 18),
            SnapCards(
              // 조건이 바뀌면 첫 카드부터 다시 보인다.
              key: ValueKey((_query, sort, openOnly)),
              width: 110,
              gap: 29,
              count: stores.length,
              builder: (i, width) => SearchTile(
                photo: SampleDrink(stores[i].photo),
                name: highlight(stores[i].name, _query, AppText.itemName),
                address: stores[i].dong,
                width: width,
                closed: !stores[i].open,
                onTap: () => openStore(book, stores[i]),
              ),
            ),
          ],
        ),
      if (sellers.isNotEmpty)
        StoreSection(
          border: false,
          bottom: 0,
          children: [
            SectionTitle('이 메뉴를 파는 매장', count: sellers.length),
            const SizedBox(height: 22),
            for (final s in sellers)
              storeTile(
                s,
                menus: 1,
                markedName: highlight(s.name, _query, AppText.itemName),
                markedMenus: TextSpan(
                  children: [
                    highlight(_menu(s)!.name, _query, AppText.itemSub),
                    TextSpan(text: ' ${won(_menu(s)!.price)}'),
                  ],
                ),
              ),
          ],
        ),
    ];
  }
}
