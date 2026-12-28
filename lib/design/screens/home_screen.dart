import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/motion.dart';
import '../../widgets/pickup_logo.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/top_nav.dart';
import '../drink.dart';
import '../place_sheet.dart';
import '../sample_stores.dart';
import '../store_filter.dart';
import '../store_parts.dart';
import 'search_screen.dart';

enum HomeSort {
  near('가까운 순'),
  orders('주문많은 순'),
  favorites('찜 많은 순');

  const HomeSort(this.label);

  final String label;
}

/// 홈을 열면서 함께 띄울 시트. 가이드 목록에서 쓴다.
enum HomeSheet { place, sort }

typedef SampleReorder = ({
  String name,
  String summary,
  bool open,
  String photo,
});

/// 최근 주문 5건. 같은 점포는 하나만 보인다(F-REORDR).
const sampleReorders = <SampleReorder>[
  (
    name: '힘이나는커피생활 본점',
    summary: '아메리카노 외 2건, 9,300원',
    open: true,
    photo: 'coffee_latte',
  ),
  (
    name: '파도에스프레소 명동점',
    summary: '콘파냐 외 1건, 7,800원',
    open: false,
    photo: 'coffee_iced',
  ),
  (name: '초록찻집 을지로점', summary: '레몬티, 5,500원', open: true, photo: 'fruit_tea'),
  (
    name: '달빛로스터스 광화문점',
    summary: '크림라떼 외 3건, 21,000원',
    open: true,
    photo: 'coffee_cream',
  ),
  (
    name: '고래커피 시청점',
    summary: '콜드브루, 4,900원',
    open: true,
    photo: 'coffee_latte',
  ),
];

/// 홈(Figma 13:1052). 모양은 시안, 동작과 문구는 명세(F-STRLST · F-LOCSET · F-REORDR)를 따른다.
class HomeSampleScreen extends StatefulWidget {
  const HomeSampleScreen({
    super.key,
    required this.book,
    this.stores = sampleStores,
    this.sheet,
    this.onTab,
  });

  final PlaceBook book;
  final List<SampleStore> stores;
  final HomeSheet? sheet;

  /// 하단 메뉴를 누르면 그 순서를 준다.
  final ValueChanged<int>? onTab;

  @override
  State<HomeSampleScreen> createState() => _HomeSampleScreenState();
}

class _HomeSampleScreenState extends State<HomeSampleScreen>
    with StoreFilter<HomeSampleScreen, HomeSort> {
  Animation<double>? _entering;

  @override
  PlaceBook get book => widget.book;

  @override
  Map<HomeSort, String> get sorts => {
    for (final s in HomeSort.values) s: s.label,
  };

  @override
  HomeSort get near => HomeSort.near;

  @override
  HomeSort get unplaced => HomeSort.orders;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.sheet == null || _entering != null) return;
    // 화면이 다 들어온 뒤에 시트를 띄운다.
    _entering = ModalRoute.of(context)!.animation!
      ..addStatusListener(_openFirstSheet);
    _openFirstSheet(_entering!.status);
  }

  void _openFirstSheet(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _entering!.removeStatusListener(_openFirstSheet);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      switch (widget.sheet!) {
        case HomeSheet.place:
          choosePlace(book);
        case HomeSheet.sort:
          openSort();
      }
    });
  }

  @override
  void dispose() {
    _entering?.removeStatusListener(_openFirstSheet);
    super.dispose();
  }

  void _openSearch() => appNav.push<void>(
    AppScreen.search,
    args: BackScope(
      screen: AppScreen.search,
      child: SearchSampleScreen(book: book),
    ),
  );

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: const _Header(),
    controller: scroll,
    sections: [_search(), _reorders(), _nearby()],
    nav: SampleNav(index: 0, onTab: widget.onTab),
  );

  Widget _search() => StoreSection(
    top: false,
    children: [
      Tappable(
        onTap: _openSearch,
        child: SearchLook(
          child: KeepWordsText(
            '매장명, 메뉴검색',
            style: AppText.item.copyWith(color: AppColors.hint),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Tappable(
        onTap: () => choosePlace(book),
        // 시안의 선은 자리를 차지하지 않는다. Container 는 선만큼 안쪽으로 민다.
        child: DecoratedBox(
          decoration: outlineBox(12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 4, 18, 4),
            child: Row(
              children: [
                const SizedBox.square(
                  dimension: 44,
                  child: Center(child: AppIcon('pin', size: 22)),
                ),
                Expanded(
                  child: KeepWordsText(
                    book.current ?? '설정한 위치가 없습니다',
                    style: AppText.item,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 18),
      filterBar(),
    ],
  );

  Widget _reorders() => StoreSection(
    side: 0,
    bottom: 21, // 카드의 누르는 칸이 시안보다 7 길다.
    children: [
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 22),
        child: SectionTitle('나의 주문내역'),
      ),
      const SizedBox(height: 18),
      SnapCards(
        width: 253,
        gap: 18,
        count: sampleReorders.length,
        builder: (i, _) {
          final item = sampleReorders[i];
          return ReorderTile(
            photo: SampleDrink(item.photo),
            name: item.name,
            summary: item.summary,
            closed: !item.open,
            onReorder: noop,
          );
        },
      ),
    ],
  );

  Widget _nearby() {
    final stores = sortStores(onlyOpen(widget.stores), switch (sort) {
      HomeSort.near => [byNear],
      HomeSort.orders => [byOrders, byFavorites, byName],
      HomeSort.favorites => [byFavorites, byOrders, byName],
    });
    return StoreSection(
      border: false,
      bottom: 0,
      children: [
        SectionTitle('주변 점포', count: stores.length),
        const SizedBox(height: 22),
        if (stores.isEmpty)
          EmptyStores(
            widget.stores.isEmpty ? '주변 매장이 없습니다.' : EmptyStores.closed,
          ),
        for (final s in stores) storeTile(s, menus: 3),
      ],
    );
  }
}

/// 고정된 머리줄. 로고는 시안처럼 장바구니를 뺀 너비의 가운데에 온다.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(24, 0, 24, 6),
    child: Row(
      children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: 8),
            child: Center(child: PickupLogo.row()),
          ),
        ),
        CartButton(count: 4, onTap: noop),
      ],
    ),
  );
}
