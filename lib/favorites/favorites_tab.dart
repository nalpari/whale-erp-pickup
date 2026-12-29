import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../home/home_location.dart';
import '../home/home_models.dart';
import '../home/list_parts.dart';
import '../member/member_scope.dart';
import '../navigation/app_nav.dart';
import '../navigation/screens.dart';
import '../store/store_widgets.dart' show Loading;
import '../widgets/app_theme.dart';
import 'favorite_state.dart';

enum FavoriteSort {
  near('가까운 순'),
  recent('최근 찜한 순'),
  name('가나다 순');

  const FavoriteSort(this.label);
  final String label;
}

typedef _Row = (StoreSummary store, double? meters, DateTime at);

/// 찜 탭 내용: 즐겨찾기 목록(S-FVLIST · PL-FAVSTR). 회원만 연다.
class FavoritesTab extends StatefulWidget {
  const FavoritesTab({super.key});

  static const page = 20;

  @override
  State<FavoritesTab> createState() => _FavoritesTabState();
}

class _FavoritesTabState extends State<FavoritesTab> {
  final _query = TextEditingController();

  /// 받은 목록의 검색어.
  String _q = '';

  /// 마지막으로 요청한 검색어(응답 전에도 바뀐다).
  String _asked = '';
  List<FavoriteItem>? _items;
  ApiException? _error;

  /// null 이면 기본(위치가 있으면 가까운 순, 없으면 최근 찜한 순, FAV-10).
  FavoriteSort? _sort;
  bool _openOnly = false;
  int _shown = FavoritesTab.page;
  bool _cardsLoading = false;
  bool _cardsFailed = false;

  /// 겹친 목록 요청은 마지막 것만 반영한다.
  int _seq = 0;
  int _settled = 0;
  late final AppLifecycleListener _life;

  bool get _active => appNav.tab.value == AppScreen.favorites;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _onResume);
    appNav.tab.addListener(_onTab);
    homeLocation.addListener(_onLocation);
    favorites.addListener(_onFavorites);
    // 찜 탭을 연 채 로그인하면 이 화면이 새로 만들어져 _onTab 이 불리지 않는다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _active &&
          _seq == 0 &&
          MemberScope.read(context).value != null) {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _life.dispose();
    appNav.tab.removeListener(_onTab);
    homeLocation.removeListener(_onLocation);
    favorites.removeListener(_onFavorites);
    _query.dispose();
    super.dispose();
  }

  /// 찜 탭을 열 때마다 받는다 — 다른 화면에서 넣은 찜이 보이게. 보던 자리는 유지한다.
  void _onTab() {
    if (_active) _load(keepView: _items != null);
  }

  /// 앱으로 돌아오면 영업중 · 찜 수 · 오래된 카드를 다시 받는다.
  void _onResume() {
    if (_active && _items != null) _load(keepView: true);
  }

  void _onLocation() {
    final keep = homeLocation.keepView;
    setState(() {
      if (!keep) _shown = FavoritesTab.page;
    });
    if (!keep) _toTop();
    _fillCards();
  }

  /// 점포 메인이나 이 화면에서 찜을 바꿨다. 뺀 점포는 바로 목록에서 사라진다.
  void _onFavorites() {
    // 찜 전송이 끝났으면 목록을 다시 받는다(보내는 중에 받은 목록에는 그 점포가 없을 수 있다).
    // 첫 목록을 받는 중이면 새로 받아 그 응답을 버린다.
    if (favorites.settled != _settled) {
      _settled = favorites.settled;
      if (_active) _load(keepView: _items != null);
    }
    setState(() {});
    _fillCards();
  }

  Future<void> _load({bool keepView = false}) async {
    final seq = ++_seq;
    // 다시 받을 때는 [검색]을 누르지 않은 입력값이 아니라 보던 목록의 검색어로 받는다.
    final q = keepView ? _q : _query.text.trim();
    _asked = q;
    final v = favorites.version;
    if (!keepView) {
      setState(() {
        _items = null;
        _error = null;
        _shown = FavoritesTab.page;
      });
      _toTop();
    }
    try {
      final r = await FavoriteApi.list(q);
      if (!mounted || seq != _seq) return;
      favorites.seen([
        for (final i in r)
          (id: i.store.id, count: i.store.favorites, fav: true),
      ], since: v);
      setState(() {
        _items = r;
        _q = q;
        _error = null;
      });
      _fillCards();
    } on ApiException catch (e) {
      if (!mounted || seq != _seq) return;
      // 다시 받다 실패하면 보던 목록을 유지한다.
      if (keepView && _items != null) return;
      setState(() => _error = e);
    }
  }

  FavoriteSort get _effectiveSort {
    final s =
        _sort ??
        (homeLocation.place != null ? FavoriteSort.near : FavoriteSort.recent);
    return s == FavoriteSort.near && homeLocation.place == null
        ? FavoriteSort.recent
        : s;
  }

  /// 뺀 찜 · 숨긴 점포는 빼고 센다.
  List<_Row> _rows({bool? openOnly}) {
    final place = homeLocation.place;
    final rows = <_Row>[
      for (final i in _items ?? const <FavoriteItem>[])
        if ((favorites.isFav(i.store.id) ?? true) &&
            !storeCards.hidden(i.store.id) &&
            (!(openOnly ?? _openOnly) || i.store.isOpen))
          (i.store, distanceTo(place, i.store), i.at),
    ];
    final sort = _effectiveSort;
    rows.sort((a, b) {
      final c = switch (sort) {
        // 좌표가 없는 점포는 뒤로.
        FavoriteSort.near =>
          a.$2 == null
              ? (b.$2 == null ? 0 : 1)
              : b.$2 == null
              ? -1
              : a.$2!.compareTo(b.$2!),
        FavoriteSort.recent => b.$3.compareTo(a.$3),
        FavoriteSort.name => 0,
      };
      return c != 0 ? c : a.$1.name.compareTo(b.$1.name);
    });
    return rows;
  }

  Future<void> _fillCards() async {
    if (_cardsLoading || _items == null) return;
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
    if (!_cardsFailed) _fillCards();
  }

  void _toTop() {
    final c = PrimaryScrollController.maybeOf(context);
    if (c != null && c.hasClients) c.jumpTo(0);
  }

  void _changed(VoidCallback change) {
    setState(() {
      change();
      _shown = FavoritesTab.page;
    });
    _toTop();
    _fillCards();
  }

  Future<void> _openSort() async {
    final s = await appNav.sheet<FavoriteSort>(
      SortSheet(
        values: FavoriteSort.values,
        current: _effectiveSort,
        label: (s) => s.label,
      ),
      drag: true,
    );
    if (s == null) return;
    // 위치 없이 가까운 순을 선택하면 위치부터 정한다. 정하지 않고 닫으면 정렬은 그대로다(FAV-10).
    if (s == FavoriteSort.near && homeLocation.place == null) {
      await homeLocation.open();
      if (!mounted || homeLocation.place == null) return;
    }
    _changed(() => _sort = s);
  }

  /// 검색어를 지우고 정렬 · [영업중]을 기본값으로(FAV-11).
  void _reset() {
    _query.clear();
    _sort = null;
    _openOnly = false;
    storeCards.forgetHidden();
    _load();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis == Axis.vertical &&
        n.metrics.extentAfter < 300 &&
        !_cardsLoading &&
        !_cardsFailed &&
        _shown < _rows().length) {
      setState(() => _shown += FavoritesTab.page);
      _fillCards();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final rows = _items == null ? const <_Row>[] : _rows();
    final visible = <(_Row, StoreCard)>[];
    for (final r in rows.take(_shown)) {
      if (!storeCards.has(r.$1.id)) break;
      final c = storeCards[r.$1.id];
      if (c != null) visible.add((r, c));
    }
    final waiting = visible.length < math.min(_shown, rows.length);
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: CustomScrollView(
        primary: true,
        slivers: [
          SliverToBoxAdapter(child: _controls()),
          // 탭을 처음 열기 전에는 아무것도 보이지 않는다(숨은 탭에서 로딩 표시가 돌지 않게).
          if (_seq == 0)
            const SliverToBoxAdapter()
          else if (_items == null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _error != null
                  ? Loading<Object>(
                      data: null,
                      error: _error,
                      onRetry: _load,
                      builder: (_) => const SizedBox(),
                    )
                  : const Center(child: CircularProgressIndicator()),
            )
          else if (rows.isEmpty)
            SliverFillRemaining(hasScrollBody: false, child: _empty())
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.side,
                  20,
                  AppSpace.side,
                  4,
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: '검색 결과 '),
                      TextSpan(
                        text: '${rows.length}',
                        style: const TextStyle(color: AppColors.primary),
                      ),
                      const TextSpan(text: '곳'),
                    ],
                  ),
                  style: AppText.body,
                ),
              ),
            ),
            SliverList.list(
              children: [
                for (final (r, c) in visible)
                  StoreRow(r.$1, r.$2, c, below: _RemoveButton(r.$1.id)),
              ],
            ),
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

  /// 빈 목록 문구 셋(FAV-11 · FAV-13 · FAV-17).
  Widget _empty() {
    final List<String> lines;
    if (_rows(openOnly: false).isNotEmpty) {
      lines = ['영업중인 매장이 없습니다.'];
    } else if (_q.isNotEmpty) {
      lines = ['검색결과가 없습니다.'];
    } else {
      lines = ['즐겨찾는 매장이 없습니다', '매장 화면의 찜으로 즐겨찾기에 추가합니다'];
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(lines.first, style: AppText.body),
          for (final l in lines.skip(1)) Text(l, style: AppText.small),
        ],
      ),
    );
  }

  Widget _controls() => ColoredBox(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.side, 16, AppSpace.side, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SearchInput(
            controller: _query,
            hint: '매장명이나 메뉴 이름으로 찾습니다.',
            onSubmit: _load,
            // 검색어를 모두 지우면 전체 목록으로 돌아간다.
            onChanged: (t) {
              if (t.trim().isEmpty && (_q.isNotEmpty || _asked.isNotEmpty)) {
                _load();
              }
            },
          ),
          const SizedBox(height: 12),
          FilterBar(
            sortLabel: _effectiveSort.label,
            onSort: _openSort,
            openOnly: _openOnly,
            onOpen: () => _changed(() => _openOnly = !_openOnly),
            onReset: _reset,
          ),
        ],
      ),
    ),
  );
}

/// [★ 찜 삭제] — 확인창 없이 바로 뺀다(FAV-02).
class _RemoveButton extends StatelessWidget {
  const _RemoveButton(this.storeId);

  final int storeId;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => favorites.toggle(storeId),
    style: TextButton.styleFrom(
      foregroundColor: AppColors.primary,
      textStyle: AppText.small.copyWith(fontFamily: AppText.family),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    ),
    icon: const Icon(Icons.star, size: 14),
    label: const Text('찜 삭제'),
  );
}
