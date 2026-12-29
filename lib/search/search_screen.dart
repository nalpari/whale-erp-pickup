import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../favorites/favorite_state.dart';
import '../home/home_location.dart';
import '../home/home_models.dart';
import '../home/list_parts.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../store/store_models.dart' show Json;
import '../store/store_widgets.dart' show CartButton, Loading;
import '../widgets/app_theme.dart';
import '../widgets/format.dart';

enum SearchSort {
  near('가까운 순'),
  popular('인기순');

  const SearchSort(this.label);
  final String label;
}

/// [메뉴] 섹션 한 줄: 점포와 맞은 메뉴 가운데 대표 메뉴 하나(F-STRSCH).
typedef MenuHit = ({StoreSummary store, String menu, int price});

typedef SearchResult = ({List<StoreSummary> stores, List<MenuHit> menus});

abstract final class SearchApi {
  static Future<SearchResult> search(String q) => parsed(
    'GET /pickup/stores/search',
    () => api.get('/pickup/stores/search', query: {'q': q}),
    (j) => (
      stores: items(j['stores'] as Json, StoreSummary.fromJson),
      menus: items(j['menuStores'] as Json, (i) {
        final m = i['menu'] as Json;
        return (
          store: StoreSummary.fromJson(i),
          menu: m['name'] as String,
          price: m['priceAmount'] as int,
        );
      }),
    ),
  );
}

/// 최근 검색어. 기기에만 저장하고 서버로 보내지 않는다(F-STRSCH).
abstract final class RecentSearches {
  static const _key = 'search.recent';
  static const max = 10;

  static Future<List<String>> load() async {
    final p = await SharedPreferences.getInstance();
    try {
      return p.getStringList(_key) ?? [];
    } catch (e, st) {
      // 저장값이 깨졌으면 없는 것으로 본다.
      FlutterError.reportError(
        FlutterErrorDetails(exception: e, stack: st, library: 'RecentSearches'),
      );
      return [];
    }
  }

  static Future<List<String>> _save(List<String> list) async {
    await (await SharedPreferences.getInstance()).setStringList(_key, list);
    return list;
  }

  /// 맨 위에 넣는다. 이미 있으면 맨 위로 옮기고, 10개를 넘으면 가장 오래된 것을 지운다.
  static Future<List<String>> add(String q) async =>
      _save([q, ...(await load()).where((r) => r != q)].take(max).toList());

  static Future<List<String>> remove(String q) async =>
      _save((await load()).where((r) => r != q).toList());

  static Future<List<String>> clear() => _save([]);
}

/// 점포 · 메뉴 검색(F-STRSCH). 홈 검색창에서 연다.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  /// [매장] 섹션은 20곳씩, [메뉴] 섹션은 10곳씩 이어 보인다.
  static const storePage = 20;
  static const menuPage = 10;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

typedef _StoreRow = (StoreSummary store, double? meters);
typedef _MenuRow = (MenuHit hit, double? meters);

class _SearchScreenState extends State<SearchScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<String> _recent = [];

  /// 찾은 검색어. null 이면 아직 찾지 않아 최근 검색어를 보인다.
  String? _q;
  SearchResult? _result;
  ApiException? _error;
  int _seq = 0;

  /// null 이면 기본(위치가 있으면 가까운 순, 없으면 인기순).
  SearchSort? _sort;
  bool _openOnly = false;
  int _storeShown = SearchScreen.storePage;
  int _menuShown = SearchScreen.menuPage;
  bool _cardsLoading = false;
  bool _cardsFailed = false;

  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    // 앱으로 돌아오면 오래된 카드(만료된 사진 주소)를 다시 받는다.
    _life = AppLifecycleListener(onResume: _fillCards);
    homeLocation.addListener(_onLocation);
    RecentSearches.load().then((r) {
      if (mounted) setState(() => _recent = r);
    });
  }

  @override
  void dispose() {
    _life.dispose();
    homeLocation.removeListener(_onLocation);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onLocation() {
    if (!homeLocation.keepView) _resetView();
    setState(() {});
    _fillCards();
  }

  void _resetView() {
    _storeShown = SearchScreen.storePage;
    _menuShown = SearchScreen.menuPage;
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _search([String? text]) async {
    final q = (text ?? _input.text).trim();
    if (q.isEmpty) return;
    _input.text = q;
    FocusScope.of(context).unfocus();
    final seq = ++_seq;
    setState(() {
      _q = q;
      _result = null;
      _error = null;
      _cardsFailed = false;
      _resetView();
    });
    RecentSearches.add(q).then((r) {
      if (mounted) setState(() => _recent = r);
    });
    final v = favorites.version;
    try {
      final r = await SearchApi.search(q);
      if (!mounted || seq != _seq) return;
      favorites.seen([
        for (final s in [...r.stores, ...r.menus.map((m) => m.store)])
          (id: s.id, count: s.favorites, fav: null),
      ], since: v);
      setState(() => _result = r);
      _fillCards();
    } on ApiException catch (e) {
      if (mounted && seq == _seq) setState(() => _error = e);
    }
  }

  SearchSort get _effectiveSort {
    final s = _sort ?? SearchSort.near;
    return s == SearchSort.near && homeLocation.place == null
        ? SearchSort.popular
        : s;
  }

  /// 가까운 순(좌표가 없는 점포는 뒤로) · 인기순(주문 많은 순 > 찜 > 이름).
  int _compare(StoreSummary a, double? da, StoreSummary b, double? db) {
    final c = switch (_effectiveSort) {
      SearchSort.near =>
        da == null
            ? (db == null ? 0 : 1)
            : db == null
            ? -1
            : da.compareTo(db),
      SearchSort.popular =>
        b.orders != a.orders
            ? b.orders.compareTo(a.orders)
            : b.favorites.compareTo(a.favorites),
    };
    return c != 0 ? c : a.name.compareTo(b.name);
  }

  bool _keep(StoreSummary s, {bool? openOnly}) =>
      !storeCards.hidden(s.id) && (!(openOnly ?? _openOnly) || s.isOpen);

  /// [매장] 섹션은 거리로 제한하지 않는다.
  List<_StoreRow> _storeRows({bool? openOnly}) {
    final place = homeLocation.place;
    return [
      for (final s in _result?.stores ?? const <StoreSummary>[])
        if (_keep(s, openOnly: openOnly)) (s, distanceTo(place, s)),
    ]..sort((a, b) => _compare(a.$1, a.$2, b.$1, b.$2));
  }

  /// [메뉴] 섹션은 기준 위치가 있으면 5km 안만(좌표가 없는 점포는 빼고).
  List<_MenuRow> _menuRows({bool? openOnly}) {
    final place = homeLocation.place;
    return [
      for (final m in _result?.menus ?? const <MenuHit>[])
        if (_keep(m.store, openOnly: openOnly))
          if (distanceTo(place, m.store) case final d
              when place == null || (d != null && d <= nearLimit))
            (m, d),
    ]..sort((a, b) => _compare(a.$1.store, a.$2, b.$1.store, b.$2));
  }

  Future<void> _fillCards() async {
    if (_cardsLoading || _result == null) return;
    final seq = _seq;
    final ids = {
      for (final r in _storeRows().take(_storeShown)) r.$1.id,
      for (final r in _menuRows().take(_menuShown)) r.$1.store.id,
    };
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
      // 받는 사이 새로 찾았으면 앞 검색의 실패는 새 결과와 상관없다.
      _cardsFailed = seq == _seq;
    }
    if (!mounted) return;
    setState(() => _cardsLoading = false);
    if (!_cardsFailed) _fillCards();
  }

  void _changed(VoidCallback change) {
    setState(() {
      change();
      _resetView();
    });
    _fillCards();
  }

  Future<void> _openSort() async {
    final s = await appNav.sheet<SearchSort>(
      SortSheet(
        values: SearchSort.values,
        current: _effectiveSort,
        label: (s) => s.label,
      ),
      drag: true,
    );
    if (s == null) return;
    // 위치 없이 가까운 순을 선택하면 위치 설정 바텀시트를 연다. 정하지 않으면 정렬은 그대로다.
    if (s == SearchSort.near && homeLocation.place == null) {
      await homeLocation.open();
      if (!mounted || homeLocation.place == null) return;
    }
    _changed(() => _sort = s);
  }

  bool _more(bool canMore, VoidCallback grow) {
    if (canMore && !_cardsLoading && !_cardsFailed) {
      setState(grow);
      _fillCards();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(
    screen: AppScreen.search,
    background: Colors.white,
    action: const CartButton(),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.side,
            12,
            AppSpace.side,
            12,
          ),
          child: SearchInput(
            controller: _input,
            hint: '매장명이나 메뉴 이름으로 찾습니다.',
            autofocus: true,
            onSubmit: _search,
          ),
        ),
        Expanded(child: _q == null ? _recentList() : _results()),
      ],
    ),
  );

  Widget _recentList() {
    // 최근 검색어가 없으면 그 영역을 표시하지 않는다.
    if (_recent.isEmpty) return const SizedBox();
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.side, 8, 8, 0),
          child: Row(
            children: [
              const Expanded(child: Text('최근 검색어', style: AppText.strong)),
              TextButton(
                onPressed: () async {
                  final r = await RecentSearches.clear();
                  if (mounted) setState(() => _recent = r);
                },
                child: const Text('전체 삭제'),
              ),
            ],
          ),
        ),
        for (final r in _recent)
          ListTile(
            contentPadding: const EdgeInsets.only(
              left: AppSpace.side,
              right: 8,
            ),
            title: Text(r, style: AppText.body),
            onTap: () => _search(r),
            trailing: IconButton(
              tooltip: '삭제',
              icon: const Icon(Icons.close, size: 18, color: AppColors.muted),
              onPressed: () async {
                final list = await RecentSearches.remove(r);
                if (mounted) setState(() => _recent = list);
              },
            ),
          ),
      ],
    );
  }

  Widget _results() {
    final result = _result;
    if (result == null) {
      return _error != null
          ? Loading<Object>(
              data: null,
              error: _error,
              onRetry: () => _search(_q),
              builder: (_) => const SizedBox(),
            )
          : const Center(child: CircularProgressIndicator());
    }
    final stores = _storeRows();
    final menus = _menuRows();
    final q = _q!;
    final storeVisible = _withCards(stores.take(_storeShown), (r) => r.$1.id);
    final menuVisible = _withCards(
      menus.take(_menuShown),
      (r) => r.$1.store.id,
    );
    final waiting =
        storeVisible.length < math.min(_storeShown, stores.length) ||
        menuVisible.length < math.min(_menuShown, menus.length);
    return NotificationListener<ScrollNotification>(
      onNotification: (n) =>
          n.metrics.axis == Axis.vertical &&
          n.metrics.extentAfter < 300 &&
          _more(
            _menuShown < menus.length,
            () => _menuShown += SearchScreen.menuPage,
          ),
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.side),
              child: FilterBar(
                sortLabel: _effectiveSort.label,
                onSort: _openSort,
                openOnly: _openOnly,
                onOpen: () => _changed(() => _openOnly = !_openOnly),
                // 정렬 · [영업중]만 기본값으로 돌린다. 검색어는 유지한다.
                onReset: () => _changed(() {
                  _sort = null;
                  _openOnly = false;
                }),
              ),
            ),
          ),
          if (stores.isEmpty && menus.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              // [영업중]으로 모두 가려졌으면 따로 알린다.
              child: Center(
                child: Text(
                  _storeRows(openOnly: false).isNotEmpty ||
                          _menuRows(openOnly: false).isNotEmpty
                      ? '영업중인 매장이 없습니다.'
                      : '검색결과가 없습니다.',
                  style: AppText.body,
                ),
              ),
            )
          else ...[
            // 한 섹션만 없으면 그 섹션을 표시하지 않는다.
            if (stores.isNotEmpty) ...[
              _title('매장', stores.length),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 168,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (n) =>
                        n.metrics.extentAfter < 200 &&
                        _more(
                          _storeShown < stores.length,
                          () => _storeShown += SearchScreen.storePage,
                        ),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.side - 6,
                      ),
                      children: [
                        for (final (r, c) in storeVisible)
                          _StoreCardTile(r.$1, c, q),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (menus.isNotEmpty) ...[
              _title('이 메뉴를 파는 매장', menus.length),
              SliverList.list(
                children: [
                  for (final (r, c) in menuVisible)
                    StoreRow(
                      r.$1.store,
                      r.$2,
                      c,
                      query: q,
                      line: TextSpan(
                        children: [
                          highlight(r.$1.menu, q, AppText.small),
                          TextSpan(text: ' ${won(r.$1.price)}'),
                        ],
                      ),
                    ),
                ],
              ),
            ],
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: _cardsFailed
                    ? Center(
                        child: TextButton(
                          onPressed: () {
                            setState(() => _cardsFailed = false);
                            _fillCards();
                          },
                          child: const Text('다시 시도'),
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

  /// 카드를 받은 데까지만. 받지 못한 다음 줄부터는 [다시 시도] 아래로 미룬다.
  List<(T, StoreCard)> _withCards<T>(Iterable<T> rows, int Function(T) id) {
    final out = <(T, StoreCard)>[];
    for (final r in rows) {
      if (!storeCards.has(id(r))) break;
      final c = storeCards[id(r)];
      if (c != null) out.add((r, c));
    }
    return out;
  }

  Widget _title(String text, int count) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.side, 24, AppSpace.side, 8),
      child: Row(
        children: [
          Text(text, style: AppText.section),
          const SizedBox(width: 6),
          CountBadge(count),
        ],
      ),
    ),
  );
}

/// [매장] 섹션 카드: 사진 · 점포명 · 동 단위 주소(위치가 있어도 거리 대신, F-STRSCH).
class _StoreCardTile extends StatelessWidget {
  const _StoreCardTile(this.store, this.card, this.query);

  final StoreSummary store;
  final StoreCard card;
  final String query;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => appNav.push<void>(
      AppScreen.storeMain,
      args: (storeId: store.id, productId: null),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: SizedBox(
        width: 104,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StorePhoto(store.isOpen, card.imageUrl, size: 104),
            const SizedBox(height: 8),
            Text.rich(
              highlight(store.name, query, AppText.strong),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (card.address != null)
              Text(
                dongAddress(card.address!),
                style: AppText.small,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    ),
  );
}
