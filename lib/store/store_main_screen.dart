import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../api/api_client.dart';
import '../favorites/favorite_state.dart';
import '../member/member_api.dart';
import '../member/member_scope.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/badges.dart';
import '../widgets/buttons.dart';
import '../widgets/photo.dart';
import 'store_models.dart';
import 'store_widgets.dart';

typedef _Data = ({StoreHead head, StoreMenus menus});

/// 점포 메인(F-STRMAN · PL-STRMAI) — 사진 · 점포 머리 · 카테고리 탭 · 메뉴 목록.
class StoreMainScreen extends StatefulWidget {
  const StoreMainScreen(this.args, {super.key});

  final StoreArgs args;

  @override
  State<StoreMainScreen> createState() => _StoreMainScreenState();
}

class _StoreMainScreenState extends State<StoreMainScreen>
    with SingleTickerProviderStateMixin {
  static const _tabsHeight = 56.0;

  final _scroll = ScrollController();
  final _filled = ValueNotifier(false);
  final _selected = ValueNotifier(0);
  late final AppLifecycleListener _life;
  _Data? _data;
  ApiException? _error;
  List<GlobalKey> _sectionKeys = [];
  List<GlobalKey> _chipKeys = [];
  double _topBar = 0;
  double _photoHeight = 0;

  /// 진행 중인 읽기. 겹쳐 부르면 이것을 함께 기다린다.
  Future<void>? _loading;

  /// 탭 · [전체 카테고리]로 옮긴 뒤 고객이 다시 스크롤할 때까지 누른 탭을 유지한다(SMN-15).
  bool _held = false;

  // 탭 이동. animateTo 는 이동하는 동안 누르기를 막아(IgnorePointer) 두 번째 탭이 이동만 끊고 멈춘다.
  // 프레임마다 jumpTo 로 옮겨 이동 중에도 탭을 받는다.
  late final _jump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  )..addListener(_jumpStep);
  var _jumpFrom = 0.0;
  var _jumpTo = 0.0;

  void _jumpStep() {
    if (!_scroll.hasClients) return;
    final t = Curves.easeOut.transform(_jump.value);
    _scroll.jumpTo(_jumpFrom + (_jumpTo - _jumpFrom) * t);
  }

  int get _storeId => widget.args.storeId;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _load);
    _selected.addListener(_showChip);
    _load();
  }

  Member? _member;

  /// 로그인하고 돌아오면 그 회원의 찜 여부를 다시 읽는다.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final member = MemberScope.of(context).value;
    if (member?.email == _member?.email) return;
    _member = member;
    if (_data != null) _load();
  }

  @override
  void dispose() {
    _life.dispose();
    _jump.dispose();
    _scroll.dispose();
    _filled.dispose();
    _selected.dispose();
    super.dispose();
  }

  /// 들어올 때 · 당겨서 새로고침 · 앱 복귀 때 다시 읽는다(SMN-10).
  /// 읽는 중에 또 부르면 새로 보내지 않고 같은 읽기를 기다린다 — 첫 읽기 중 앱 복귀 등.
  Future<void> _load() =>
      _loading ??= _fetch().whenComplete(() => _loading = null);

  Future<void> _fetch() async {
    final v = favorites.version;
    try {
      final (head, menus) = await (
        StoreApi.head(_storeId),
        StoreApi.menus(_storeId),
      ).wait;
      favorites.seen([
        (
          id: _storeId,
          count: head.favoriteCount,
          fav: _member != null ? head.isFavorite : null,
        ),
      ], since: v);
      if (!mounted) return;
      setState(() {
        _data = (head: head, menus: menus);
        _error = null;
        // 분류 수가 같으면 키를 유지해 탭 줄 가로 위치 · 분류 서브트리를 다시 만들지 않는다.
        if (_sectionKeys.length != menus.sections.length) {
          _sectionKeys = [for (final _ in menus.sections) GlobalKey()];
          _chipKeys = [for (final _ in menus.sections) GlobalKey()];
        }
        if (_selected.value >= menus.sections.length) _selected.value = 0;
      });
      // 목록 길이가 바뀌었을 수 있어 머리줄 · 탭을 스크롤 없이 다시 맞춘다.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _sync(_scroll.position);
      });
    } on ParallelWaitError<
      (StoreHead?, StoreMenus?),
      (AsyncError?, AsyncError?)
    > catch (e) {
      // StoreApi 는 ApiException 만 던진다.
      final failure =
          (e.errors.$1?.error ?? e.errors.$2?.error)! as ApiException;
      if (!mounted) return;
      // 보고 있던 화면은 유지하고 알리기만 한다.
      // 이 화면이 맨 위일 때만 알린다(메뉴 상세 · 전체 분류 시트 · 사진 크게 보기가 떠 있으면 생략).
      if (_data != null) {
        if (ModalRoute.of(context)?.isCurrent ?? false) {
          appNav.toast(failure.message);
        }
      } else {
        setState(() => _error = failure);
      }
    }
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  /// 분류 [i] 의 첫 줄이 고정된 막대 · 탭 줄 바로 아래에 오는 스크롤 위치.
  /// getOffsetToReveal 이 고정된 머리(사진 · 탭 줄) 높이를 이미 빼고 준다.
  double? _offsetOf(int i) {
    final box = _sectionKeys[i].currentContext?.findRenderObject();
    if (box == null) return null;
    return RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical || n.depth != 0) return false;
    if (n is UserScrollNotification) {
      _held = false;
      _jump.stop();
    }
    _sync(n.metrics);
    return false;
  }

  /// 스크롤 위치로 머리줄 색과 선택 탭을 맞춘다.
  void _sync(ScrollMetrics m) {
    _filled.value = m.pixels >= _photoHeight - _topBar - 1;
    if (!_held && _sectionKeys.isNotEmpty) {
      var index = 0;
      if (m.maxScrollExtent > 0 && m.pixels >= m.maxScrollExtent - 1) {
        index = _sectionKeys.length - 1;
      } else {
        for (var i = 0; i < _sectionKeys.length; i++) {
          final o = _offsetOf(i);
          if (o != null && o <= m.pixels + 1) index = i;
        }
      }
      _selected.value = index;
    }
  }

  void _goTo(int i) {
    final o = _offsetOf(i);
    if (o == null || !_scroll.hasClients) return;
    _held = true;
    _selected.value = i;
    final p = _scroll.position;
    _jumpFrom = p.pixels;
    _jumpTo = o.clamp(p.minScrollExtent, p.maxScrollExtent);
    _jump.forward(from: 0);
  }

  /// 선택한 탭이 가로 스크롤 밖이면 보이게 옮긴다.
  void _showChip() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final i = _selected.value;
      final c = i < _chipKeys.length ? _chipKeys[i].currentContext : null;
      if (c == null || !c.mounted) return;
      // 탭 줄만 옮긴다 — Scrollable.ensureVisible 은 세로 목록까지 움직여 이동을 끊는다.
      Scrollable.of(c).position.ensureVisible(
        c.findRenderObject()!,
        alignment: 0.5,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  Future<void> _openAll() async {
    final sections = _data!.menus.sections;
    final i = await appNav.sheet<int>(
      _CategorySheet([for (final s in sections) s.name], _selected.value),
    );
    if (i == null) return;
    // 시트를 연 사이 다시 읽어 분류가 바뀌었을 수 있어 분류 ID 로 찾는다.
    final now = _data!.menus.sections.indexWhere((s) => s.id == sections[i].id);
    if (now >= 0) _goTo(now);
  }

  @override
  Widget build(BuildContext context) {
    _topBar =
        MediaQuery.paddingOf(context).top + ScreenFrame.headerHeightOf(context);
    _photoHeight = max(MediaQuery.sizeOf(context).width * 0.8, _topBar + 1);
    return ValueListenableBuilder(
      valueListenable: _filled,
      builder: (context, filled, child) => ScreenFrame(
        screen: AppScreen.storeMain,
        title: _data?.head.name,
        header: _data == null
            ? HeaderLook.plain
            : filled
            ? HeaderLook.overPhotoFilled
            : HeaderLook.overPhoto,
        background: Colors.white,
        action: CartButton(round: _data != null && !filled),
        child: child!,
      ),
      child: Loading<_Data>(
        data: _data,
        error: _error,
        onRetry: _retry,
        builder: _content,
      ),
    );
  }

  Widget _content(_Data d) {
    final menus = d.menus;
    return RefreshIndicator(
      onRefresh: _load,
      edgeOffset: _topBar,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _PhotoHeader(d.head.images, _photoHeight, _topBar),
            ),
            SliverToBoxAdapter(child: _Head(d.head, widget.args)),
            const SliverToBoxAdapter(
              child: SizedBox(
                height: 8,
                child: ColoredBox(color: AppColors.page),
              ),
            ),
            if (menus.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: Text(
                    '준비된 메뉴가 없습니다.',
                    style: AppText.body,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            if (menus.sections.isNotEmpty)
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabsHeader(
                  names: [for (final s in menus.sections) s.name],
                  keys: _chipKeys,
                  selected: _selected,
                  onTap: _goTo,
                  onAll: _openAll,
                ),
              ),
            for (var i = 0; i < menus.sections.length; i++)
              SliverToBoxAdapter(
                child: KeyedSubtree(
                  key: _sectionKeys[i],
                  child: _SectionView(
                    menus.sections[i],
                    _storeId,
                    first: i == 0,
                  ),
                ),
              ),
            if (menus.uncategorized.isNotEmpty)
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    for (final m in menus.uncategorized) _MenuRow(m, _storeId),
                  ],
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }
}

/// 맨 위 사진. 내리면 머리줄 높이까지 접혀 위쪽 막대 바탕이 된다(SMN-08).
class _PhotoHeader extends SliverPersistentHeaderDelegate {
  _PhotoHeader(this.images, this.maxExtent, this.minExtent);

  final List<String?> images;
  @override
  final double maxExtent;
  @override
  final double minExtent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      SizedBox.expand(
        child: ClipRect(
          child: Stack(
            children: [
              Positioned(
                top: -shrinkOffset,
                left: 0,
                right: 0,
                height: maxExtent,
                child: _Photos(images),
              ),
            ],
          ),
        ),
      );

  @override
  bool shouldRebuild(_PhotoHeader old) =>
      old.images != images ||
      old.maxExtent != maxExtent ||
      old.minExtent != minExtent;
}

/// 점포 사진 슬라이드와 「1/N」(SMN-12). 누르면 화면 가득 본다.
class _Photos extends StatefulWidget {
  const _Photos(this.images);

  final List<String?> images;

  @override
  State<_Photos> createState() => _PhotosState();
}

class _PhotosState extends State<_Photos> {
  var _page = 0;

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    if (images.isEmpty) return const AppPhoto(null);
    return Stack(
      children: [
        PageView.builder(
          itemCount: images.length,
          onPageChanged: (p) => setState(() => _page = p),
          itemBuilder: (_, i) => GestureDetector(
            onTap: () => appNav.photo(images[i]),
            child: Semantics(
              image: true,
              label: '점포 사진 ${i + 1}',
              child: AppPhoto(images[i]),
            ),
          ),
        ),
        if (images.length > 1)
          Positioned(
            right: 12,
            bottom: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.shade,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: Text(
                  '${min(_page, images.length - 1) + 1}/${images.length}',
                  style: AppText.badge,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 점포명 · 소개 · 주문수 · 찜 수 · [매장정보] · [찜] · 오늘의 공지(SMN-06 · 07).
class _Head extends StatelessWidget {
  const _Head(this.head, this.args);

  final StoreHead head;
  final StoreArgs args;

  void _openInfo() => appNav.push<void>(AppScreen.storeInfo, args: args);

  @override
  Widget build(BuildContext context) {
    final notice = head.notice;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.side, 20, AppSpace.side, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(child: Text(head.name, style: AppText.name)),
              if (!head.isOpen) ...[
                const SizedBox(width: 8),
                Text(
                  '준비중',
                  style: AppText.small.copyWith(color: AppColors.error),
                ),
              ],
            ],
          ),
          if (head.introduction != null) ...[
            const SizedBox(height: 4),
            Text(head.introduction!, style: AppText.small),
          ],
          const SizedBox(height: 4),
          // 찜 여부 · 수는 즐겨찾기 목록 · 홈과 같은 값을 보인다(FAV-07).
          ListenableBuilder(
            listenable: favorites,
            builder: (context, _) {
              final id = args.storeId;
              final count = favorites.count(id, head.favoriteCount);
              // 비회원에게는 늘 ☆(S-FVTOGL). 읽을 때 [favorites] 에 넣은 값만 쓴다 —
              // head.isFavorite 는 회원이 바뀐 뒤 다시 읽지 못하면 앞 회원의 값이다.
              final isMember = MemberScope.of(context).value != null;
              final on = isMember && (favorites.isFav(id) ?? false);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '주문수 : ${head.orderCount}   ★ $count',
                    style: AppText.small,
                    semanticsLabel: '주문수 ${head.orderCount}, 찜 $count',
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton.outline(
                          '매장정보',
                          icon: Icons.place_outlined,
                          onTap: _openInfo,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Semantics(
                          toggled: on,
                          child: AppButton.outline(
                            '찜',
                            icon: on ? Icons.star : Icons.star_border,
                            onTap: isMember
                                ? () => favorites.toggle(id)
                                : askLogin,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          if (notice != null) ...[
            const SizedBox(height: 14),
            InkWell(
              onTap: _openInfo,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      notice.content,
                      style: AppText.small,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 고정되는 카테고리 탭 줄과 [전체 카테고리](SMN-02 · 15).
class _TabsHeader extends SliverPersistentHeaderDelegate {
  _TabsHeader({
    required this.names,
    required this.keys,
    required this.selected,
    required this.onTap,
    required this.onAll,
  });

  final List<String> names;
  final List<GlobalKey> keys;
  final ValueNotifier<int> selected;
  final ValueChanged<int> onTap;
  final VoidCallback onAll;

  @override
  double get maxExtent => _StoreMainScreenState._tabsHeight;
  @override
  double get minExtent => _StoreMainScreenState._tabsHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlaps,
  ) => SizedBox.expand(
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.tabLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: selected,
              builder: (context, current, _) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.side),
                child: Row(
                  children: [
                    for (var i = 0; i < names.length; i++)
                      Padding(
                        key: keys[i],
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(names[i]),
                          selected: i == current,
                          showCheckmark: false,
                          selectedColor: AppColors.ink,
                          backgroundColor: Colors.white,
                          labelStyle: AppText.small.copyWith(
                            color: i == current ? Colors.white : AppColors.ink,
                          ),
                          shape: const StadiumBorder(
                            side: BorderSide(color: AppColors.fieldLine),
                          ),
                          onSelected: (_) => onTap(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: onAll,
            tooltip: '전체 카테고리',
            icon: const Icon(Icons.expand_more, color: AppColors.ink),
          ),
        ],
      ),
    ),
  );

  @override
  bool shouldRebuild(_TabsHeader old) => old.names != names || old.keys != keys;
}

/// [전체 카테고리] 바텀시트. 선택한 분류의 번호를 돌려준다.
class _CategorySheet extends StatelessWidget {
  const _CategorySheet(this.names, this.selected);

  final List<String> names;
  final int selected;

  @override
  Widget build(BuildContext context) => BackScope(
    child: SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.side, 20, 8, 8),
            child: Row(
              children: [
                const Expanded(child: Text('전체 카테고리', style: AppText.section)),
                IconButton(
                  onPressed: appNav.back,
                  tooltip: '닫기',
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (var i = 0; i < names.length; i++)
                  ListTile(
                    title: Text(
                      names[i],
                      style: i == selected ? AppText.strong : AppText.body,
                    ),
                    selected: i == selected,
                    onTap: () => appNav.close(i),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// 1단계 분류 하나 — 분류 이름 제목, 바로 배정한 메뉴, 2단계 분류 묶음(SMN-02).
class _SectionView extends StatelessWidget {
  const _SectionView(this.section, this.storeId, {required this.first});

  final MenuSection section;
  final int storeId;
  final bool first;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!first) const Divider(height: 1, color: AppColors.tabLine),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.side, 20, AppSpace.side, 4),
        child: Text(section.name, style: AppText.section),
      ),
      for (final m in section.menus) _MenuRow(m, storeId),
      for (final g in section.groups) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.side,
            16,
            AppSpace.side,
            0,
          ),
          child: Text('| ${g.name}', style: AppText.strong),
        ),
        for (final m in g.menus) _MenuRow(m, storeId),
      ],
    ],
  );
}

/// 메뉴 한 줄. 일시품절은 흐리게 하고 누를 수 없다(SMN-05).
class _MenuRow extends StatelessWidget {
  const _MenuRow(this.menu, this.storeId);

  final MenuItem menu;
  final int storeId;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.side,
        vertical: 10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpace.radius),
            child: SizedBox.square(
              dimension: 76,
              child: AppPhoto(menu.imageUrl),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (menu.badges.isNotEmpty) ...[
                  Badges(menu.badges),
                  const SizedBox(height: 4),
                ],
                Text(menu.name, style: AppText.strong),
                if (menu.description != null)
                  Text(menu.description!, style: AppText.small),
                const SizedBox(height: 4),
                PriceText(menu.priceAmount, menu.listPriceAmount),
              ],
            ),
          ),
        ],
      ),
    );
    if (menu.isSoldOut) {
      return Semantics(
        label: '일시품절',
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(opacity: 0.35, child: row),
            Text(
              '일시품절',
              style: AppText.strong.copyWith(color: AppColors.error),
            ),
          ],
        ),
      );
    }
    return InkWell(
      onTap: () => appNav.push<void>(
        AppScreen.menuDetail,
        args: (storeId: storeId, productId: menu.productId),
      ),
      child: row,
    );
  }
}
