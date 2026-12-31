import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../api/api_client.dart';
import '../cart/cart_state.dart';
import '../favorites/favorite_state.dart';
import '../member/member_api.dart';
import '../member/member_scope.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_theme.dart';
import '../widgets/badges.dart';
import '../widgets/buttons.dart';
import '../widgets/empty_view.dart';
import '../widgets/format.dart';
import '../widgets/keep_words.dart';
import '../widgets/layer_sheet.dart';
import '../widgets/motion.dart';
import '../widgets/pay_box.dart';
import '../widgets/photo.dart';
import '../widgets/product_tiles.dart';
import '../widgets/store_list.dart' show InfoButton;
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
  /// 고정된 탭 줄과 분류 제목 사이.
  static const _titleGap = 14.0;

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
    duration: AppMotion.travel,
  )..addListener(_jumpStep);
  var _jumpFrom = 0.0;
  var _jumpTo = 0.0;

  void _jumpStep() {
    if (!_scroll.hasClients) return;
    final t = AppMotion.travelCurve.transform(_jump.value);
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

  /// 분류 [i] 의 제목이 고정된 막대 · 탭 줄 아래 [_titleGap] 에 오는 스크롤 위치.
  /// getOffsetToReveal 이 고정된 머리(사진 · 탭 줄) 높이를 이미 빼고 준다.
  double? _offsetOf(int i) {
    final box = _sectionKeys[i].currentContext?.findRenderObject();
    if (box == null) return null;
    return RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset -
        _titleGap;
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
    if (AppMotion.still(context)) {
      _scroll.jumpTo(_jumpTo);
    } else {
      _jump.forward(from: 0);
    }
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
        duration: AppMotion.move(context, AppMotion.tab),
        curve: AppMotion.curve,
      );
    });
  }

  Future<void> _openAll() async {
    final sections = _data!.menus.sections;
    final i = await appNav.layerSheet<int>(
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
    // 시안은 너비 375 에 상태 표시줄 아래 369 다.
    _photoHeight = max(
      MediaQuery.paddingOf(context).top +
          MediaQuery.sizeOf(context).width * 369 / 375,
      _topBar + 1,
    );
    // 장바구니가 바뀌면 아래 [장바구니 보기]를 다시 그린다.
    return ListenableBuilder(
      listenable: Listenable.merge([_filled, cart]),
      builder: (context, child) => ScreenFrame(
        screen: AppScreen.storeMain,
        title: _data?.head.name,
        header: _data == null
            ? HeaderLook.plain
            : _filled.value
            ? HeaderLook.overPhotoFilled
            : HeaderLook.overPhoto,
        background: Colors.white,
        action: CartButton(round: _data != null && !_filled.value),
        bottom: _cartBar(context),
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

  /// 이 점포 메뉴가 장바구니에 있으면 [장바구니 보기](담긴 수량 · 총금액). 다른 점포 메뉴만 있으면 보이지 않는다(S-SMMENU).
  Widget? _cartBar(BuildContext context) {
    final c = cart.value;
    if (_data == null || c.isEmpty || c.storeId != widget.args.storeId) {
      return null;
    }
    void open() => appNav.push<void>(AppScreen.cart);
    final label = '장바구니 보기 ${c.count}';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpace.side,
        8,
        AppSpace.side,
        8 + MediaQuery.paddingOf(context).bottom,
      ),
      // 가격을 아직 받지 못했으면(연결 실패) 수량만 보인다. 금액 버튼은 받은 높이를 다 채우므로 제 높이로 줄인다.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (c.totalAmount case final total?)
            AmountButton(label, amount: total, onTap: open)
          else
            AppButton(label, onTap: open),
        ],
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
              delegate: _PhotoHeader(
                d.head.images,
                _photoHeight,
                _topBar,
                open: d.head.isOpen,
              ),
            ),
            SliverToBoxAdapter(child: _Head(d.head, widget.args)),
            const SliverToBoxAdapter(
              child: ColoredBox(
                color: AppColors.page,
                child: SizedBox(height: 10),
              ),
            ),
            if (menus.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpace.edge,
                    vertical: 40,
                  ),
                  child: EmptyView(icon: 'empty_store', title: '준비된 메뉴가 없습니다.'),
                ),
              ),
            if (menus.sections.isNotEmpty) ...[
              // 탭 줄의 위 여백 8 을 더하면 시안의 32 다.
              const SliverToBoxAdapter(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.tabLine)),
                  ),
                  child: SizedBox(height: 24),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabsHeader(
                  names: [for (final s in menus.sections) s.name],
                  keys: _chipKeys,
                  selected: _selected,
                  onTap: _goTo,
                  onAll: _openAll,
                  chip: max(
                    40,
                    MediaQuery.textScalerOf(context).scale(14) * 1.5 + 8,
                  ),
                ),
              ),
            ],
            for (var i = 0; i < menus.sections.length; i++)
              SliverToBoxAdapter(
                child: _SectionView(
                  menus.sections[i],
                  _storeId,
                  titleKey: _sectionKeys[i],
                  first: i == 0,
                ),
              ),
            if (menus.uncategorized.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.edge,
                    22,
                    AppSpace.edge,
                    6,
                  ),
                  child: _MenuList(menus.uncategorized, _storeId),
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
/// 준비중이면 상태 표시줄 아래에 띠를 겹친다. ← 와 장바구니는 머리줄이라 띠 위에서 눌린다.
class _PhotoHeader extends SliverPersistentHeaderDelegate {
  _PhotoHeader(
    this.images,
    this.maxExtent,
    this.minExtent, {
    required this.open,
  });

  final List<String?> images;
  final bool open;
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
                child: ExcludeSemantics(
                  // 다 접히면 사진은 머리줄 바탕일 뿐이다.
                  excluding: shrinkOffset >= maxExtent - minExtent - 0.5,
                  child: Stack(
                    children: [
                      Positioned.fill(child: _Photos(images)),
                      if (!open)
                        Positioned(
                          top: MediaQuery.paddingOf(context).top,
                          left: 0,
                          right: 0,
                          // 띠 위를 눌러도 밑의 사진이 받는다(크게 보기 · 넘기기).
                          child: const IgnorePointer(child: _ClosedBand()),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  bool shouldRebuild(_PhotoHeader old) =>
      old.images != images ||
      old.open != open ||
      old.maxExtent != maxExtent ||
      old.minExtent != minExtent;
}

/// 준비중 점포의 사진에 겹치는 띠. 글은 ← 와 장바구니 사이에서 줄을 바꾼다.
class _ClosedBand extends StatelessWidget {
  const _ClosedBand();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    // 한 줄이면 시안과 같은 높이 79 다.
    padding: const EdgeInsets.symmetric(horizontal: 66, vertical: 24.5),
    color: AppColors.band,
    child: MediaQuery.withClampedTextScaling(
      // 더 커지면 사진보다 길어진다.
      maxScaleFactor: 1.6,
      child: KeepWordsText(
        '지금은 준비중입니다.',
        textAlign: TextAlign.center,
        style: AppText.headline.copyWith(color: Colors.white),
      ),
    ),
  );
}

/// 점포 사진 슬라이드와 「1 / N」(SMN-12). 한 장이면 번호가 없다. 누르면 화면 가득 본다.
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
    final at = min(_page, images.length - 1) + 1;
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
            right: AppSpace.edge,
            bottom: 12,
            child: _PhotoCount(at, images.length),
          ),
      ],
    );
  }
}

class _PhotoCount extends StatelessWidget {
  const _PhotoCount(this.at, this.count);

  final int at;
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 34, minHeight: 20),
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: AppColors.dim,
      borderRadius: BorderRadius.circular(66),
    ),
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$at ',
              style: const TextStyle(fontWeight: FontWeight.w400),
            ),
            const TextSpan(text: '/ '),
            TextSpan(
              text: '$count',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        semanticsLabel: '$count장 중 $at번째',
        style: AppText.itemSub.copyWith(
          fontSize: 12,
          letterSpacing: -0.3,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
    ),
  );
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
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpace.edge, 25, AppSpace.edge, 0),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: KeepWordsText(head.name, style: AppText.nameLarge),
              ),
              if (!head.isOpen) const ClosedBadge(),
            ],
          ),
          const SizedBox(height: 7),
          if (head.introduction != null)
            KeepWordsText(head.introduction!, style: AppText.itemSub),
          // 찜 여부 · 수는 즐겨찾기 목록 · 홈과 같은 값을 보인다(FAV-07).
          ListenableBuilder(
            listenable: favorites,
            builder: (context, _) => _favorite(context),
          ),
          if (notice != null)
            _Notice(notice.content, onTap: _openInfo)
          else
            const SizedBox(height: 18),
        ],
      ),
    );
  }

  /// 주문수와 찜 수, [매장정보]와 [찜].
  Widget _favorite(BuildContext context) {
    final id = args.storeId;
    final count = comma(favorites.count(id, head.favoriteCount));
    // 비회원에게는 늘 ☆(S-FVTOGL). 읽을 때 [favorites] 에 넣은 값만 쓴다 —
    // head.isFavorite 는 회원이 바뀐 뒤 다시 읽지 못하면 앞 회원의 값이다.
    final isMember = MemberScope.of(context).value != null;
    final on = isMember && (favorites.isFav(id) ?? false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            Text('주문수 : ${comma(head.orderCount)}', style: AppText.itemSub),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                const AppIcon('fav', size: 15, color: AppColors.mark),
                Text(count, semanticsLabel: '찜 $count', style: AppText.itemSub),
              ],
            ),
          ],
        ),
        const SizedBox(height: 11),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.buttons,
            children: [
              Expanded(
                child: InfoButton('map_large', '매장정보', onTap: _openInfo),
              ),
              Expanded(
                child: InfoButton(
                  'fav_large',
                  '찜',
                  on: on,
                  onTap: isMember ? () => favorites.toggle(id) : askLogin,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 오늘의 공지. 두 줄까지 보이고 누르면 점포 정보로 가서 다 보인다(SMN-07).
class _Notice extends StatelessWidget {
  const _Notice(this.text, {required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.only(top: 17, bottom: 18),
      child: Row(
        spacing: 14,
        children: [
          Expanded(
            child: KeepWordsText(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.itemSub,
            ),
          ),
          const AppIcon('next', size: 14, color: AppColors.sub),
        ],
      ),
    ),
  );
}

/// 고정되는 카테고리 탭 줄과 [전체 카테고리](SMN-02 · 15).
class _TabsHeader extends SliverPersistentHeaderDelegate {
  _TabsHeader({
    required this.names,
    required this.keys,
    required this.selected,
    required this.onTap,
    required this.onAll,
    required this.chip,
  });

  final List<String> names;
  final List<GlobalKey> keys;
  final ValueNotifier<int> selected;
  final ValueChanged<int> onTap;
  final VoidCallback onAll;

  /// 탭 하나의 높이. 누르는 칸은 위아래로 2씩 크다.
  final double chip;

  @override
  double get maxExtent => chip + 20;
  @override
  double get minExtent => maxExtent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      AnimatedContainer(
        duration: AppMotion.check,
        curve: AppMotion.curve,
        color: Colors.white,
        // 고정되면 아래 선을 보인다. 선은 자리를 차지하지 않는다.
        foregroundDecoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: AppColors.tabLine.withValues(
                alpha: overlaps || shrinkOffset > 0 ? 1 : 0,
              ),
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: selected,
                builder: (context, current, _) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(AppSpace.edge, 8, 6, 8),
                  child: Row(
                    spacing: 6,
                    children: [
                      for (var i = 0; i < names.length; i++)
                        Tappable(
                          key: keys[i],
                          onTap: () => onTap(i),
                          selected: i == current,
                          child: _Chip(
                            names[i],
                            on: i == current,
                            height: chip,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Tappable(
              onTap: onAll,
              label: '전체 카테고리',
              scale: 0.9,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: AppIcon('down', size: 16, color: AppColors.ink),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.edge - 14),
          ],
        ),
      );

  @override
  bool shouldRebuild(_TabsHeader old) =>
      old.names != names || old.keys != keys || old.chip != chip;
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, {required this.on, required this.height});

  final String text;
  final bool on;
  final double height;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.check,
    curve: AppMotion.curve,
    height: height,
    margin: const EdgeInsets.symmetric(vertical: 2),
    constraints: const BoxConstraints(minWidth: 62),
    padding: const EdgeInsets.symmetric(horizontal: 13),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: on ? AppColors.ink : Colors.white,
      border: Border.all(color: on ? AppColors.ink : AppColors.soft),
      borderRadius: BorderRadius.circular(100),
    ),
    child: Text(
      text,
      maxLines: 1,
      style: AppText.itemSub.copyWith(
        fontWeight: on ? FontWeight.w600 : FontWeight.w400,
        color: on ? Colors.white : AppColors.ink,
      ),
    ),
  );
}

/// [전체 카테고리] 바텀시트. 선택한 분류의 번호를 돌려준다.
class _CategorySheet extends StatelessWidget {
  const _CategorySheet(this.names, this.selected);

  final List<String> names;
  final int selected;

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: '전체 카테고리',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < names.length; i++)
          Tappable(
            onTap: () => appNav.close(i),
            selected: i == selected,
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(vertical: 12),
              alignment: Alignment.centerLeft,
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.rowLine)),
              ),
              child: KeepWordsText(
                names[i],
                style: i == selected
                    ? AppText.item.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      )
                    : AppText.item,
              ),
            ),
          ),
      ],
    ),
  );
}

/// 1단계 분류 하나 — 분류 이름 제목, 바로 배정한 메뉴, 2단계 분류 묶음(SMN-02).
/// 1단계 분류가 바뀌는 곳은 구분선으로 나눈다.
class _SectionView extends StatelessWidget {
  const _SectionView(
    this.section,
    this.storeId, {
    required this.titleKey,
    required this.first,
  });

  final MenuSection section;
  final int storeId;

  /// 탭으로 옮길 때 이 제목을 탭 줄 아래에 맞춘다.
  final GlobalKey titleKey;
  final bool first;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(
      AppSpace.edge,
      first ? _StoreMainScreenState._titleGap : 22,
      AppSpace.edge,
      6,
    ),
    decoration: first
        ? null
        : const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.tabLine)),
          ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          key: titleKey,
          header: true,
          child: KeepWordsText(section.name, style: AppText.headline),
        ),
        const SizedBox(height: 18),
        _MenuList(section.menus, storeId),
        for (final g in section.groups) ...[
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: KeepWordsText(g.name, style: AppText.subTitle),
          ),
          const SizedBox(height: 14),
          _MenuList(g.menus, storeId),
        ],
        const SizedBox(height: 16),
      ],
    ),
  );
}

/// 메뉴 줄 목록. 일시품절은 흐리게 덮고 누를 수 없다(SMN-05).
class _MenuList extends StatelessWidget {
  const _MenuList(this.menus, this.storeId);

  final List<MenuItem> menus;
  final int storeId;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, m) in menus.indexed) ...[
        if (i > 0) const SizedBox(height: 16),
        PriceTile(
          photo: AppPhoto(m.imageUrl),
          name: m.name,
          description: m.description ?? '',
          price: m.priceAmount,
          originalPrice: m.listPriceAmount,
          badges: m.badges,
          soldOut: m.isSoldOut,
          onTap: () => appNav.push<void>(
            AppScreen.menuDetail,
            args: (storeId: storeId, productId: m.productId),
          ),
        ),
      ],
    ],
  );
}
