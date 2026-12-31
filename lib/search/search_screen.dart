import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../favorites/favorite_state.dart';
import '../home/home_location.dart';
import '../home/home_models.dart';
import '../home/list_parts.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../store/store_models.dart' show Json;
import '../store/store_widgets.dart' show CartButton, Loading;
import '../widgets/input_box.dart' show ClearButton;
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/product_tiles.dart';
import '../widgets/small_button.dart';
import '../widgets/store_list.dart';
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

  /// 마지막으로 로그인한 회원. 다른 회원이 로그인했는지 가르는 데만 쓴다.
  static const _ownerKey = 'search.owner';

  /// 회원이 바뀌어 지울 때마다 올라간다. 열려 있는 검색 화면이 목록을 다시 읽는다.
  static final cleared = ValueNotifier<int>(0);

  /// 회원이 로그인했다. 앞에 로그인했던 다른 회원의 것이면 지운다. 비회원 때 찾은 것은 그대로다(F-STRSCH).
  static Future<void> signedIn(String email) => _guard((p) async {
    final owner = _ownerOf(email);
    final before = p.getString(_ownerKey);
    await p.setString(_ownerKey, owner);
    if (before != null && before != owner) {
      await p.remove(_key);
      cleared.value++;
    }
  });

  /// 로그아웃 · 탈퇴 — 이 기기의 최근 검색어를 지운다(F-STRSCH · F-WTHDRW).
  static Future<void> signedOut() => _guard((p) async {
    await p.remove(_key);
    await p.remove(_ownerKey);
    cleared.value++;
  });

  static Future<void> _guard(
    Future<void> Function(SharedPreferences p) run,
  ) async {
    try {
      await run(await SharedPreferences.getInstance());
    } catch (e, st) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: e, stack: st, library: 'RecentSearches'),
      );
    }
  }

  /// 이메일을 기기에 그대로 두지 않는다. 같은 회원인지만 가르면 된다(FNV-1a 32비트).
  static String _ownerOf(String email) {
    var h = 0x811c9dc5;
    for (final c in utf8.encode(email.trim().toLowerCase())) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(16);
  }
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
    RecentSearches.cleared.addListener(_loadRecent);
    _loadRecent();
  }

  void _loadRecent() => RecentSearches.load().then((r) {
    if (mounted) setState(() => _recent = r);
  });

  final _deleteHold = DeleteHold();

  @override
  void dispose() {
    _deleteHold.dispose();
    _life.dispose();
    homeLocation.removeListener(_onLocation);
    RecentSearches.cleared.removeListener(_loadRecent);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onLocation() {
    if (!homeLocation.keepView) _resetView();
    setState(() {});
    _fillCards();
  }

  /// 처음부터 다시 보인 횟수. 가로 카드도 이 값이 바뀌면 첫 카드로 돌아간다.
  var _view = 0;

  void _resetView() {
    _view++;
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

  /// 영업중 먼저, 그다음 가까운 순(좌표가 없는 점포는 뒤로) · 인기순(주문 많은 순 > 찜 > 이름).
  int _compare(StoreSummary a, double? da, StoreSummary b, double? db) {
    final open = openFirst(a, b);
    if (open != 0) return open;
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
    final s = await openSortSheet({
      for (final s in SearchSort.values) s: s.label,
    }, _effectiveSort);
    if (s == null) return;
    // 위치 없이 가까운 순을 선택하면 위치 설정 바텀시트를 연다. 정하지 않으면 정렬은 그대로다.
    if (s == SearchSort.near && homeLocation.place == null) {
      await homeLocation.open(late: true);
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
    child: NotificationListener<ScrollNotification>(
      onNotification: (n) {
        hideKeyboardOnDrag(n);
        // 값싼 조건을 먼저 본다. 메뉴 줄 계산은 바닥 가까이에서만 한다.
        return n.metrics.axis == Axis.vertical &&
            n.metrics.extentAfter < 300 &&
            _q != null &&
            _result != null &&
            _more(
              _menuShown < _menuRows().length,
              () => _menuShown += SearchScreen.menuPage,
            );
      },
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverToBoxAdapter(child: _controls()),
          ...(_q == null ? _recentList() : _results()),
        ],
      ),
    ),
  );

  /// 묶음 사이의 회색 띠.
  static const _band = SliverToBoxAdapter(
    child: ColoredBox(color: AppColors.page, child: SizedBox(height: 10)),
  );

  /// 회색 띠 아래의 묶음 하나.
  static List<Widget> _box(Widget section) => [
    _band,
    SliverToBoxAdapter(child: section),
  ];

  /// 검색칸과 필터 줄 묶음.
  Widget _controls() => StoreSection(
    top: false,
    children: [
      SearchInput(
        controller: _input,
        label: '매장 · 메뉴 검색어',
        hint: '매장명이나 메뉴 이름으로 찾습니다.',
        maxLength: 50,
        autofocus: true,
        onSearch: _search,
      ),
      const SizedBox(height: 18),
      FilterBar(
        sort: _effectiveSort.label,
        onSort: _openSort,
        openOnly: _openOnly,
        onOpenOnly: () => _changed(() => _openOnly = !_openOnly),
        // 정렬 · [영업중]만 기본값으로 돌린다. 검색어는 유지한다.
        onReset: () => _changed(() {
          _sort = null;
          _openOnly = false;
        }),
      ),
    ],
  );

  /// 시안이 없어 DESIGN.md 의 목록 규칙을 따른다: 제목 줄 오른쪽 끝에 [전체 삭제],
  /// 줄은 위아래 16 · 사이 선(tabLine) · 이름 itemName.
  List<Widget> _recentList() {
    // 최근 검색어가 없으면 그 영역을 표시하지 않는다.
    if (_recent.isEmpty) return const [];
    return _box(
      StoreSection(
        border: false,
        bottom: 16,
        children: [
          Row(
            children: [
              const Expanded(child: SectionTitle('최근 검색어')),
              SmallButton.line(
                '전체 삭제',
                onTap: () async {
                  final r = await RecentSearches.clear();
                  if (mounted) setState(() => _recent = r);
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final (i, r) in _recent.indexed)
            _RecentRow(
              r,
              last: i == _recent.length - 1,
              onTap: () => _search(r),
              onRemove: () async {
                if (!_deleteHold.take()) return;
                final list = await RecentSearches.remove(r);
                if (mounted) setState(() => _recent = list);
              },
            ),
        ],
      ),
    );
  }

  List<Widget> _results() {
    final result = _result;
    if (result == null) {
      return _box(
        StoreSection(
          border: false,
          bottom: 0,
          children: [
            if (_error != null)
              Loading<Object>(
                data: null,
                error: _error,
                onRetry: () => _search(_q),
                builder: (_) => const SizedBox(),
              )
            else
              const Padding(
                padding: EdgeInsets.only(top: 18, bottom: 40),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      );
    }
    final stores = _storeRows();
    final menus = _menuRows();
    if (stores.isEmpty && menus.isEmpty) {
      return _box(
        StoreSection(
          border: false,
          bottom: 0,
          children: [
            // [영업중]으로 모두 가려졌으면 따로 알린다.
            EmptyStores(
              _storeRows(openOnly: false).isNotEmpty ||
                      _menuRows(openOnly: false).isNotEmpty
                  ? EmptyStores.closed
                  : EmptyStores.none,
            ),
          ],
        ),
      );
    }
    final q = _q!;
    final storeVisible = _withCards(stores.take(_storeShown), (r) => r.$1.id);
    final menuVisible = _withCards(
      menus.take(_menuShown),
      (r) => r.$1.store.id,
    );
    final waiting =
        storeVisible.length < math.min(_storeShown, stores.length) ||
        menuVisible.length < math.min(_menuShown, menus.length);
    final state = _cardsFailed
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
        : null;
    Widget storeTile(int i, double width, {bool photo = true}) {
      final (r, c) = storeVisible[i];
      return SearchTile(
        photo: photo ? storePhoto(r.$1, c) : const SizedBox(),
        name: highlight(r.$1.name, q, AppText.itemName),
        address: c.address == null ? null : dongAddress(c.address!),
        width: width,
        closed: !r.$1.isOpen,
        onTap: () => openStore(r.$1),
      );
    }

    // 한 섹션만 없으면 그 섹션을 표시하지 않는다.
    return [
      if (stores.isNotEmpty)
        ..._box(
          StoreSection(
            side: 0,
            bottom: 25, // 카드의 줄 높이가 시안보다 3 길다.
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
                child: SectionTitle('매장', count: stores.length, capped: true),
              ),
              const SizedBox(height: 18),
              NotificationListener<ScrollNotification>(
                onNotification: (n) =>
                    n.metrics.axis == Axis.horizontal &&
                    n.metrics.extentAfter < 200 &&
                    _more(
                      _storeShown < stores.length,
                      () => _storeShown += SearchScreen.storePage,
                    ),
                child: SnapCards(
                  // 검색 · 정렬 · [영업중] · 기준 위치가 바뀌면 첫 카드부터 다시 보인다.
                  key: ValueKey(_view),
                  width: 110,
                  gap: 29,
                  count: storeVisible.length,
                  builder: storeTile,
                  // 화면에서 먼 카드는 사진을 받지 않는다.
                  far: (i, width) => storeTile(i, width, photo: false),
                ),
              ),
              // 메뉴 섹션이 없으면 [다시 시도] · 기다림은 여기에 보인다.
              if (menus.isEmpty && state != null)
                Padding(padding: const EdgeInsets.only(top: 16), child: state),
            ],
          ),
        ),
      if (menus.isNotEmpty) ...[
        ..._box(
          StoreSection(
            border: false,
            bottom: 22,
            children: [
              SectionTitle('이 메뉴를 파는 매장', count: menus.length, capped: true),
            ],
          ),
        ),
        ...storeCardSlivers([
          for (final (r, c) in menuVisible)
            Padding(
              key: ValueKey(r.$1.store.id),
              padding: const EdgeInsets.only(bottom: 19),
              child: StoreCardTile(
                r.$1.store,
                r.$2,
                c,
                markedName: highlight(r.$1.store.name, q, AppText.itemName),
                markedMenus: TextSpan(
                  children: [
                    highlight(r.$1.menu, q, AppText.itemSub),
                    TextSpan(text: ' ${won(r.$1.price)}'),
                  ],
                ),
              ),
            ),
        ], footer: state),
      ],
    ];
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
}

/// 최근 검색어 한 줄. 누르면 그 검색어로 찾고, 오른쪽 X 는 그 줄만 삭제한다.
class _RecentRow extends StatelessWidget {
  const _RecentRow(
    this.text, {
    required this.last,
    required this.onTap,
    required this.onRemove,
  });

  final String text;
  final bool last;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: AppColors.tabLine)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Tappable(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: KeepWordsText(text, style: AppText.itemName),
            ),
          ),
        ),
        ClearButton(
          label: '$text 삭제',
          onTap: onRemove,
          align: Alignment.centerRight,
        ),
      ],
    ),
  );
}
