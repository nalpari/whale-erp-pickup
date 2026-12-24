import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../navigation/screens.dart';

import '../store/store_widgets.dart' show Loading;
import '../widgets/app_theme.dart';
import '../widgets/photo.dart';
import '../widgets/sheet_frame.dart';
import 'home_models.dart';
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
  Located? _loc;
  List<StoreSummary>? _stores;
  ApiException? _error;

  /// null 이면 기본 정렬(위치가 있으면 가까운순, 없으면 주문많은 순).
  StoreSort? _sort;
  bool _openOnly = false;

  /// 받은 카드. 요청했는데 오지 않은 점포(그사이 숨겨짐)는 null 이다.
  final _cards = <int, StoreCard?>{};
  int _shown = HomeTab.page;
  bool _cardsLoading = false;
  bool _cardsFailed = false;
  late final AppLifecycleListener _life;

  Place? get _place => _loc?.place;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _onResume);
    LocationStore.withdrawals.addListener(_onWithdrawn);
    _relocate();
    _load();
  }

  @override
  void dispose() {
    _life.dispose();
    LocationStore.withdrawals.removeListener(_onWithdrawn);
    super.dispose();
  }

  /// 앱으로 돌아오면 현재 위치를 다시 본다 — 그사이 권한이나 기기 위치를 껐을 수 있다.
  /// 고객이 정한 주소는 바꾸지 않는다.
  void _onResume() {
    if (locationFlowBusy) return;
    if (_place == null || _place!.isCurrent || _loc!.failed) _relocate();
  }

  /// 동의를 철회하면(위치 시트 · 환경설정) 읽어 둔 현재 위치를 버리고 마지막 주소를 쓴다.
  Future<void> _onWithdrawn() async {
    if (!(_place?.isCurrent ?? true)) return;
    final saved = await LocationStore.savedAddress();
    if (mounted && (_place?.isCurrent ?? true)) {
      _setLoc((place: saved, failed: false));
    }
  }

  Future<void>? _relocating;

  /// 기준 위치를 바꿀 때마다 올린다. 스스로 읽는 동안 고객이 위치를 정했으면 읽은 값을 버린다.
  int _locSeq = 0;

  /// 겹쳐 부르면 앞의 것을 기다린다(위치를 두 번 읽지 않는다).
  Future<void> _relocate() => _relocating ??= () async {
    final seq = _locSeq;
    Located r;
    try {
      r = await locate();
    } catch (e, st) {
      reportLocationError(e, st, 'locate');
      r = (place: null, failed: true);
    }
    // 돌아올 때 다시 읽은 것은 보던 자리 · 개수를 유지한다.
    if (mounted && seq == _locSeq) _setLoc(r, keepView: true);
  }().whenComplete(() => _relocating = null);

  Future<void> _load() async {
    setState(() {
      _error = null;
      _stores = null;
    });
    try {
      final s = await HomeApi.stores();
      if (!mounted) return;
      setState(() => _stores = s);
      _fillCards();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _setLoc(Located loc, {bool keepView = false}) {
    _locSeq++;
    setState(() {
      _loc = loc;
      if (!keepView) _shown = HomeTab.page;
    });
    if (!keepView) _toTop();
    _fillCards();
  }

  StoreSort get _effectiveSort {
    final s = _sort ?? StoreSort.near;
    return s == StoreSort.near && _place == null ? StoreSort.orders : s;
  }

  /// 카드 응답에 없는 점포(숨김)는 빼고 센다.
  List<(StoreSummary, double?)> _rows({bool? openOnly}) => arrange(
    [
      for (final s in _stores ?? const <StoreSummary>[])
        if (!_cards.containsKey(s.id) || _cards[s.id] != null) s,
    ],
    place: _place,
    sort: _effectiveSort,
    openOnly: openOnly ?? _openOnly,
  );

  /// 보일 점포 가운데 카드가 없는 것을 20곳씩 받는다.
  Future<void> _fillCards() async {
    if (_cardsLoading || _loc == null || _stores == null) return;
    final ids = [
      for (final r in _rows().take(_shown))
        if (!_cards.containsKey(r.$1.id)) r.$1.id,
    ];
    if (ids.isEmpty) return;
    setState(() {
      _cardsLoading = true;
      _cardsFailed = false;
    });
    try {
      for (var i = 0; i < ids.length; i += HomeTab.page) {
        final part = ids.sublist(i, math.min(i + HomeTab.page, ids.length));
        final got = {for (final c in await HomeApi.cards(part)) c.id: c};
        for (final id in part) {
          _cards[id] = got[id];
        }
      }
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

  Future<void> _openLocation() async {
    final saved = await LocationStore.savedAddress();
    final agreed = await LocationStore.agreed();
    final paused = await LocationStore.paused();
    final r = await appNav.sheet<Object>(
      LocationSheet(saved: saved, agreed: agreed, paused: paused),
      drag: true,
    );
    switch (r) {
      case Place p:
        _setLoc((place: p, failed: false));
      // 현재 위치를 읽지 못하면 앞서 읽은 현재 위치 대신 마지막 주소를 쓴다.
      case (place: final Place? p, failed: final bool f):
        _setLoc((place: p ?? saved, failed: f));
      case LocationAction.search:
        final p = await appNav.push<Place>(AppScreen.addressSearch);
        if (p != null) _setLoc((place: p, failed: false));
      // 처음 읽는 중(_loc 없음)이어도 바꿔서 늦게 끝난 읽기를 버리게 한다.
      case LocationAction.withdrawn || LocationAction.paused:
        if (_place?.isCurrent ?? true) _setLoc((place: saved, failed: false));
    }
    // 시트에서 위치 서비스 · 권한이 꺼진 것을 확인했으면 앞서 읽은 현재 위치를 더 쓰지 않는다.
    if ((_place?.isCurrent ?? false) && !await currentUsable() && mounted) {
      _setLoc((place: saved, failed: true));
    }
  }

  Future<void> _openSort() async {
    final s = await appNav.sheet<StoreSort>(
      _SortSheet(_effectiveSort),
      drag: true,
    );
    if (s == null) return;
    // 위치 없이 가까운순을 선택하면 위치부터 정한다. 정하지 않으면 정렬은 그대로다.
    if (s == StoreSort.near && _place == null) {
      await _openLocation();
      if (_place == null) return;
    }
    _changed(() => _sort = s);
  }

  void _reset() {
    // 위치는 바꾸지 않고 정렬 · 필터를 기본값으로 돌린 뒤 다시 불러온다.
    _sort = null;
    _openOnly = false;
    _cards.clear();
    _shown = HomeTab.page;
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
    final ready = _loc != null && _stores != null;
    final rows = ready ? _rows() : const <(StoreSummary, double?)>[];
    // 카드를 받은 데까지만 보인다. 받지 못한 다음 줄부터는 [다시 시도] 아래로 미룬다.
    final visible = <(StoreSummary, double?, StoreCard)>[];
    for (final r in rows.take(_shown)) {
      if (!_cards.containsKey(r.$1.id)) break;
      final c = _cards[r.$1.id];
      if (c != null) visible.add((r.$1, r.$2, c));
    }
    final waiting = visible.length < math.min(_shown, rows.length);
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: CustomScrollView(
        primary: true,
        slivers: [
          SliverToBoxAdapter(child: _controls()),
          if (!ready)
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
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  _openOnly && _rows(openOnly: false).isNotEmpty
                      ? '영업중인 매장이 없습니다.'
                      : '주변 매장이 없습니다',
                  style: AppText.body,
                ),
              ),
            )
          else ...[
            SliverToBoxAdapter(child: _Heading(rows.length)),
            SliverList.list(
              children: [for (final (s, d, c) in visible) _StoreTile(s, d, c)],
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

  Widget _controls() => ColoredBox(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.side, 16, AppSpace.side, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Field(
            color: AppColors.page,
            onTap: () => appNav.toast('검색은 준비 중입니다.'),
            child: const Row(
              children: [
                Expanded(child: Text('매장명, 메뉴검색', style: AppText.small)),
                Icon(Icons.search, color: AppColors.ink),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _Field(
            onTap: _openLocation,
            child: Row(
              children: [
                const Icon(Icons.place_outlined, color: AppColors.ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _loc == null
                        ? '위치를 확인하는 중'
                        : placeLabel(_place, failed: _loc!.failed),
                    style: AppText.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          // 주소를 쓰는 동안에는 보이지 않는다.
          if (_place?.approx ?? false)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                '정확한 위치를 사용하지 않아 거리가 실제와 다를 수 있습니다.',
                style: AppText.small,
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Chip(
                  onTap: _openSort,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          _effectiveSort.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.expand_more, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Semantics(
                  toggled: _openOnly,
                  child: _Chip(
                    on: _openOnly,
                    onTap: () => _changed(() => _openOnly = !_openOnly),
                    child: const Text('영업중'),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _Chip(
                  onTap: _reset,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.refresh, size: 18),
                      SizedBox(width: 4),
                      Text('초기화'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({required this.child, required this.onTap, this.color});

  final Widget child;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpace.radius),
      side: color == null
          ? const BorderSide(color: AppColors.fieldLine)
          : BorderSide.none,
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpace.radius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: child,
      ),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.child, required this.onTap, this.on = false});

  final Widget child;
  final VoidCallback onTap;
  final bool on;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      backgroundColor: on ? AppColors.primary : Colors.white,
      foregroundColor: on ? Colors.white : AppColors.ink,
      side: on ? null : const BorderSide(color: AppColors.fieldLine),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: const TextStyle(fontSize: 14),
    ),
    child: child,
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.count);

  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.side, 24, AppSpace.side, 8),
    child: Row(
      children: [
        const Text('주변 점포', style: AppText.section),
        const SizedBox(width: 6),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            child: Text('$count', style: AppText.badge),
          ),
        ),
      ],
    ),
  );
}

class _StoreTile extends StatelessWidget {
  const _StoreTile(this.store, this.meters, this.card);

  final StoreSummary store;
  final double? meters;
  final StoreCard card;

  @override
  Widget build(BuildContext context) {
    final address = card.address;
    final where = meters != null
        ? distanceText(meters!)
        : address == null
        ? null
        : dongAddress(address);
    return InkWell(
      onTap: () => appNav.push(
        AppScreen.storeMain,
        args: (storeId: store.id, productId: null),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.side,
          vertical: 10,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpace.radius),
              child: SizedBox.square(
                dimension: 84,
                // 준비중이면 사진 대신 「준비중」(F-STRLST).
                child: store.isOpen
                    ? AppPhoto(card.imageUrl)
                    : const ColoredBox(
                        color: AppColors.soft,
                        child: Center(
                          child: Text('준비중', style: AppText.strong),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.name,
                    style: AppText.strong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (card.menuNames.isNotEmpty)
                    Text(
                      card.menuNames.join(', '),
                      style: AppText.small,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  Text.rich(
                    TextSpan(
                      children: [
                        const WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(
                            Icons.star,
                            size: 14,
                            color: AppColors.tabOff,
                          ),
                        ),
                        TextSpan(
                          text: ' ${store.favorites}  주문수 : ${store.orders}',
                        ),
                      ],
                    ),
                    style: AppText.small,
                  ),
                  if (where != null)
                    Text.rich(
                      TextSpan(
                        children: [
                          const WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Icon(
                              Icons.place,
                              size: 14,
                              color: AppColors.tabOff,
                            ),
                          ),
                          TextSpan(text: ' $where'),
                        ],
                      ),
                      style: AppText.small,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortSheet extends StatelessWidget {
  const _SortSheet(this.current);

  final StoreSort current;

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: '정렬',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in StoreSort.values)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpace.side,
            ),
            title: Text(
              s.label,
              style: s == current ? AppText.strong : AppText.body,
            ),
            trailing: s == current
                ? const Icon(Icons.check, color: AppColors.primary)
                : null,
            selected: s == current,
            onTap: () => appNav.close(s),
          ),
      ],
    ),
  );
}
