import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../favorites/favorite_state.dart';
import '../navigation/app_nav.dart';
import '../navigation/screens.dart';
import '../store/store_widgets.dart' show Loading;
import '../widgets/app_icon.dart';
import '../widgets/app_theme.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/photo.dart';
import '../widgets/product_tiles.dart';
import '../widgets/small_button.dart';
import '../widgets/store_list.dart';
import 'home_location.dart';
import 'home_models.dart';
import 'list_parts.dart' show whereText;
import 'location.dart';
import 'location_sheet.dart';

/// 홈 탭 내용: 위치 버튼 · 정렬 · [영업중] · [초기화] · 주변 점포 목록(F-STRLST).
class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  /// 한 번에 보이는 점포 수. 목록 끝에 오면 다음 20곳을 이어 보인다.
  static const page = 20;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  List<StoreSummary>? _stores;
  ApiException? _error;

  /// null 이면 기본 정렬(위치가 있으면 가까운순, 없으면 주문많은 순).
  StoreSort? _sort;
  bool _openOnly = false;

  int _shown = HomeTab.page;
  bool _cardsLoading = false;
  bool _cardsFailed = false;
  late final AppLifecycleListener _life;

  late final _onWithdrawn = homeLocation.onWithdrawn;

  Located? get _loc => homeLocation.value;
  Place? get _place => homeLocation.place;

  /// 목록을 보일 수 있다 — 기준 위치를 정했거나, 처음 읽는 동안 기준 위치 없이 먼저 보인다.
  bool get _located => _loc != null || homeLocation.reading;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _onResume);
    homeLocation.addListener(_onLocation);
    LocationStore.withdrawals.addListener(_onWithdrawn);
    homeLocation.relocate();
    _load();
  }

  @override
  void dispose() {
    _life.dispose();
    homeLocation.removeListener(_onLocation);
    LocationStore.withdrawals.removeListener(_onWithdrawn);
    super.dispose();
  }

  /// 앱으로 돌아오면 위치와 함께 영업중 · 찜 수 · 오래된 카드를 다시 받는다. 보던 자리 · 개수는 유지한다.
  void _onResume() {
    homeLocation.onResume();
    if (_stores != null) _load(keepView: true);
  }

  /// 기준 위치가 바뀌었다(홈 · 검색 · 즐겨찾기 어디서든).
  void _onLocation() {
    final keep = homeLocation.keepView;
    setState(() {
      if (!keep) _shown = HomeTab.page;
    });
    if (!keep) _toTop();
    _fillCards();
  }

  /// 마지막으로 부른 목록 요청. 늦게 온 앞 요청의 응답은 버린다.
  int _req = 0;

  Future<void> _load({bool keepView = false}) async {
    final req = ++_req;
    if (!keepView) {
      setState(() {
        _error = null;
        _stores = null;
      });
    }
    final v = favorites.version;
    try {
      final s = await HomeApi.stores();
      if (req != _req) return;
      favorites.seen([
        for (final x in s) (id: x.id, count: x.favorites, fav: null),
      ], since: v);
      if (!mounted) return;
      setState(() => _stores = s);
      _fillCards();
    } on ApiException catch (e) {
      // 다시 받다 실패하면 보던 목록을 유지한다.
      if (mounted && !keepView && req == _req) setState(() => _error = e);
    }
  }

  StoreSort get _effectiveSort {
    final s = _sort ?? StoreSort.near;
    return s == StoreSort.near && _place == null ? StoreSort.orders : s;
  }

  /// 카드 응답에 없는 점포(숨김)는 빼고 센다.
  List<(StoreSummary, double?)> _rows({bool? openOnly}) => arrange(
    [
      for (final s in _stores ?? const <StoreSummary>[])
        if (!storeCards.hidden(s.id)) s,
    ],
    place: _place,
    sort: _effectiveSort,
    openOnly: openOnly ?? _openOnly,
  );

  /// 보일 점포 가운데 카드가 없거나 오래된 것을 20곳씩 받는다.
  Future<void> _fillCards() async {
    if (_cardsLoading || !_located || _stores == null) return;
    final ids = [for (final r in _rows().take(_shown)) r.$1.id];
    if (!storeCards.needs(ids)) {
      // [초기화] · 정렬 변경으로 보일 카드가 모두 있으면 앞의 실패 표시를 거둔다.
      if (_cardsFailed) setState(() => _cardsFailed = false);
      return;
    }
    setState(() {
      _cardsLoading = true;
      _cardsFailed = false;
    });
    try {
      await storeCards.fetch(ids);
    } on ApiException {
      _cardsFailed = true;
    }
    if (!mounted) return;
    setState(() => _cardsLoading = false);
    // 받는 사이 정렬 · 위치가 바뀌었을 수 있다.
    if (!_cardsFailed) _fillCards();
  }

  void _toTop() {
    final c = PrimaryScrollController.maybeOf(context);
    if (c != null && c.hasClients) c.jumpTo(0);
  }

  void _changed(VoidCallback change) {
    setState(() {
      change();
      _shown = HomeTab.page;
    });
    _toTop();
    _fillCards();
  }

  Future<void> _openSort() async {
    final s = await openSortSheet<StoreSort>({
      for (final s in StoreSort.values) s: s.label,
    }, _effectiveSort);
    if (s == null) return;
    // 위치 없이 가까운순을 선택하면 위치부터 정한다. 정하지 않으면 정렬은 그대로다.
    if (s == StoreSort.near && _place == null) {
      await homeLocation.open();
      if (!mounted || _place == null) return;
    }
    _changed(() => _sort = s);
  }

  void _reset() {
    // 위치는 바꾸지 않고 정렬 · 필터를 기본값으로 돌린 뒤 다시 불러온다.
    _sort = null;
    _openOnly = false;
    _shown = HomeTab.page;
    storeCards.forgetHidden();
    _load();
  }

  bool _onScroll(ScrollNotification n) {
    final rows = _rows();
    if (n.metrics.extentAfter < 300 &&
        !_cardsLoading &&
        !_cardsFailed &&
        _shown < rows.length) {
      setState(() => _shown += HomeTab.page);
      _fillCards();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final ready = _located && _stores != null;
    final rows = ready ? _rows() : const <(StoreSummary, double?)>[];
    // 카드를 받은 데까지만 보인다. 받지 못한 다음 줄부터는 [다시 시도] 아래로 미룬다.
    final visible = <(StoreSummary, double?, StoreCard)>[];
    for (final r in rows.take(_shown)) {
      if (!storeCards.has(r.$1.id)) break;
      final c = storeCards[r.$1.id];
      if (c != null) visible.add((r.$1, r.$2, c));
    }
    final waiting = visible.length < math.min(_shown, rows.length);
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: CustomScrollView(
        primary: true,
        slivers: [
          SliverToBoxAdapter(child: _controls()),
          // 묶음 사이의 회색 띠.
          const SliverToBoxAdapter(
            child: ColoredBox(
              color: AppColors.page,
              child: SizedBox(height: 10),
            ),
          ),
          if (!ready)
            SliverToBoxAdapter(
              child: _nearby(
                null,
                _error != null
                    ? Loading<Object>(
                        data: null,
                        error: _error,
                        onRetry: _load,
                        builder: (_) => const SizedBox(),
                      )
                    : const Padding(
                        padding: EdgeInsets.only(top: 18, bottom: 40),
                        child: Center(child: CircularProgressIndicator()),
                      ),
              ),
            )
          else if (rows.isEmpty)
            SliverToBoxAdapter(
              child: _nearby(
                0,
                EmptyStores(
                  _openOnly && _rows(openOnly: false).isNotEmpty
                      ? EmptyStores.closed
                      : '주변 매장이 없습니다',
                ),
              ),
            )
          else ...[
            SliverToBoxAdapter(child: _nearby(rows.length, null)),
            SliverList.list(
              children: [
                for (final (s, d, c) in visible)
                  Padding(
                    key: ValueKey(s.id),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.edge,
                      0,
                      AppSpace.edge,
                      19,
                    ),
                    child: _StoreCard(s, d, c),
                  ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _cardsFailed
                    ? Center(
                        child: SmallButton.line(
                          '다시 시도',
                          onTap: () {
                            setState(() => _cardsFailed = false);
                            _fillCards();
                          },
                        ),
                      )
                    : waiting
                    ? const Center(child: CircularProgressIndicator())
                    : const SizedBox(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 검색칸 · 위치 버튼 · 필터 줄 묶음.
  Widget _controls() {
    final where = _loc == null
        ? '위치를 확인하는 중'
        : placeLabel(_place, failed: _loc!.failed);
    return StoreSection(
      top: false,
      children: [
        Tappable(
          onTap: () => appNav.push<void>(AppScreen.search),
          child: SearchLook(
            child: KeepWordsText(
              '매장명, 메뉴검색',
              style: AppText.item.copyWith(color: AppColors.hint),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Tappable(
          onTap: homeLocation.open,
          label: '위치 설정, $where',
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
                  Expanded(child: KeepWordsText(where, style: AppText.item)),
                ],
              ),
            ),
          ),
        ),
        // 주소를 쓰는 동안에는 보이지 않는다.
        if (_place?.approx ?? false)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: KeepWordsText(
              '정확한 위치를 사용하지 않아 거리가 실제와 다를 수 있습니다.',
              style: AppText.itemSub.copyWith(color: AppColors.sub),
            ),
          ),
        const SizedBox(height: 18),
        FilterBar(
          sort: _effectiveSort.label,
          onSort: _openSort,
          openOnly: _openOnly,
          onOpenOnly: () => _changed(() => _openOnly = !_openOnly),
          onReset: _reset,
        ),
      ],
    );
  }

  /// 「주변 점포」 제목과 개수. [count] 가 없으면(불러오는 중) 개수를 숨긴다.
  Widget _nearby(int? count, Widget? state) => StoreSection(
    border: false,
    bottom: state == null ? 22 : 0,
    children: [
      SectionTitle('주변 점포', count: count),
      ?state,
    ],
  );
}

/// 점포 카드 하나. 찜 수는 찜을 넣고 빼면 바로 바뀐다.
class _StoreCard extends StatelessWidget {
  const _StoreCard(this.store, this.meters, this.card);

  final StoreSummary store;
  final double? meters;
  final StoreCard card;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: favorites,
    builder: (_, _) => StoreTile(
      // 준비중이고 사진이 없으면 글자 「준비중」만 보인다(F-STRLST).
      photo: !store.isOpen && card.imageUrl == null
          ? const SizedBox()
          : AppPhoto(card.imageUrl),
      name: store.name,
      menus: card.menuNames.take(3).join(', '),
      favorites: favorites.count(store.id, store.favorites),
      orders: store.orders,
      distance: whereText(meters, card),
      closed: !store.isOpen,
      onTap: () => appNav.push(
        AppScreen.storeMain,
        args: (storeId: store.id, productId: null),
      ),
    ),
  );
}
