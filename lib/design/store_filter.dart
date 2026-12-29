import 'package:flutter/material.dart';

import '../home/home_models.dart' show distanceText;
import '../widgets/empty_view.dart';
import '../widgets/product_tiles.dart';
import 'drink.dart';
import 'place_sheet.dart';
import 'sample_stores.dart';
import 'screens/store_screen.dart';
import 'store_parts.dart';

/// 정렬 · 영업중 · 초기화. 홈 · 검색하기 · 즐겨찾기가 화면마다 따로 갖는다.
mixin StoreFilter<W extends StatefulWidget, T> on State<W> {
  PlaceBook get book;

  /// 정렬과 이름. 시트에 보이는 순서다.
  Map<T, String> get sorts;

  /// 가까운 순. 기준 위치가 있을 때의 기본값이다.
  T get near;

  /// 기준 위치가 없어 거리를 알 수 없을 때의 기본값.
  T get unplaced;

  bool openOnly = false;
  T? _picked;

  final scroll = ScrollController();

  T get sort => _picked ?? (book.current == null ? unplaced : near);

  @override
  void initState() {
    super.initState();
    book.addListener(_refresh);
  }

  @override
  void dispose() {
    book.removeListener(_refresh);
    scroll.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  /// 조건을 바꾸고 목록의 맨 위로 간다(S-FVLIST).
  void change(VoidCallback set) {
    setState(set);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> openSort() async {
    final picked = await openSortSheet<T>(sorts, sort);
    if (picked == null || !mounted) return;
    // 위치가 없으면 가까운 순을 쓸 수 없다. 위치를 정하지 않고 닫으면 정렬은 그대로다.
    if (picked == near && book.current == null && !await choosePlace(book)) {
      return;
    }
    if (mounted) change(() => _picked = picked);
  }

  void reset() => change(() {
    _picked = null;
    openOnly = false;
  });

  Widget filterBar() => FilterBar(
    sort: sorts[sort]!,
    onSort: openSort,
    openOnly: openOnly,
    onOpenOnly: () => change(() => openOnly = !openOnly),
    onReset: reset,
  );

  List<SampleStore> onlyOpen(List<SampleStore> stores) => [
    for (final s in stores)
      if (s.open || !openOnly) s,
  ];

  /// 거리와 도보 시간. 기준 위치가 없으면 동 단위 주소.
  String where(SampleStore s) =>
      book.current == null ? s.dong : distanceText(s.meters);

  /// 점포 카드 하나와 아래 간격.
  Widget storeTile(
    SampleStore s, {
    required int menus,
    InlineSpan? markedName,
    InlineSpan? markedMenus,
    VoidCallback? onUnfavorite,
  }) => Padding(
    key: ValueKey(s.name),
    // 줄 시작 간격은 시안과 같은 113, [찜 삭제]가 있으면 135 다.
    padding: EdgeInsets.only(bottom: onUnfavorite == null ? 19 : 7),
    child: StoreTile(
      photo: SampleDrink(s.photo),
      name: s.name,
      menus: menuNames(s, menus),
      markedName: markedName,
      markedMenus: markedMenus,
      favorites: book.favoriteCount(s),
      orders: s.orders,
      distance: where(s),
      closed: !s.open,
      onTap: () => openStore(book, s),
      onUnfavorite: onUnfavorite,
    ),
  );
}

/// 묶음 안의 결과 없음. 바뀌면 낭독기가 알린다.
class EmptyStores extends StatelessWidget {
  const EmptyStores(
    this.title, {
    super.key,
    this.icon = 'empty_store',
    this.message,
    this.padding = const EdgeInsets.only(top: 18, bottom: 40),
  });

  final String title;
  final String icon;
  final String? message;
  final EdgeInsets padding;

  static const none = '검색결과가 없습니다.';
  static const closed = '영업중인 매장이 없습니다.';

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: MergeSemantics(
      child: Semantics(
        liveRegion: true,
        child: EmptyView(icon: icon, title: title, message: message),
      ),
    ),
  );
}
