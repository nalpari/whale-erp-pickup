import 'package:flutter/material.dart';

import '../../widgets/top_nav.dart';
import '../place_sheet.dart';
import '../sample_stores.dart';
import '../store_filter.dart';
import '../store_parts.dart';

enum FavoriteSort {
  near('가까운 순'),
  recent('최근 찜한 순'),
  name('가나다 순');

  const FavoriteSort(this.label);

  final String label;
}

/// 즐겨찾기(Figma 14:3317). 동작과 문구는 명세(F-FAVSTR · S-FVLIST)를 따른다.
class FavoritesSampleScreen extends StatefulWidget {
  const FavoritesSampleScreen({
    super.key,
    required this.book,
    this.query = '',
    this.onTab,
  });

  final PlaceBook book;
  final String query;
  final ValueChanged<int>? onTab;

  @override
  State<FavoritesSampleScreen> createState() => _FavoritesSampleScreenState();
}

class _FavoritesSampleScreenState extends State<FavoritesSampleScreen>
    with StoreFilter<FavoritesSampleScreen, FavoriteSort> {
  late final _query = TextEditingController(text: widget.query);

  /// 최근에 찜한 것부터.
  final _favorites = [...sampleFavorites];

  @override
  PlaceBook get book => widget.book;

  @override
  Map<FavoriteSort, String> get sorts => {
    for (final s in FavoriteSort.values) s: s.label,
  };

  @override
  FavoriteSort get near => FavoriteSort.near;

  @override
  FavoriteSort get unplaced => FavoriteSort.recent;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  void reset() {
    _query.clear();
    super.reset();
  }

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: const TopNav(title: '즐겨찾기'),
    controller: scroll,
    sections: [
      StoreSection(
        top: false,
        children: [
          SearchInput(
            controller: _query,
            label: '찜한 매장 검색어',
            hint: '매장명이나 메뉴 이름으로 찾습니다.',
            // 받아 둔 찜 안에서 찾으므로 입력하는 대로 걸러진다.
            onChanged: (_) => change(() {}),
            onSearch: () {},
          ),
          const SizedBox(height: 18),
          filterBar(),
        ],
      ),
      _list(),
    ],
    nav: SampleNav(index: 1, onTab: widget.onTab),
  );

  Widget _list() {
    if (_favorites.isEmpty) {
      return const StoreSection(
        border: false,
        bottom: 0,
        children: [
          EmptyStores(
            '즐겨찾는 매장이 없습니다.',
            icon: 'empty_favorite',
            message: '매장 화면의 찜으로 즐겨찾기에 추가합니다',
          ),
        ],
      );
    }
    final found = [
      for (final s in _favorites)
        if (hasText(s.name, _query.text) ||
            s.menus.any((m) => hasText(m.name, _query.text)))
          s,
    ];
    final open = onlyOpen(found);
    final stores = switch (sort) {
      FavoriteSort.near => sortStores(open, [byNear]),
      FavoriteSort.recent => open,
      FavoriteSort.name => sortStores(open, [byName]),
    };
    return StoreSection(
      border: false,
      bottom: 0,
      children: [
        ResultCount(stores.length, '곳'),
        const SizedBox(height: 22),
        if (stores.isEmpty)
          EmptyStores(found.isEmpty ? EmptyStores.none : EmptyStores.closed),
        for (final s in stores)
          storeTile(
            s,
            menus: 2,
            onUnfavorite: () => setState(() => _favorites.remove(s)),
          ),
      ],
    );
  }
}
