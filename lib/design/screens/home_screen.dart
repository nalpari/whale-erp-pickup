import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../home/home_models.dart' show distanceText;
import '../../navigation/app_nav.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/bottom_nav.dart';
import '../../widgets/buttons.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/layer_sheet.dart';
import '../../widgets/motion.dart';
import '../../widgets/pickup_logo.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/small_button.dart';
import '../../widgets/top_nav.dart';
import '../drink.dart';

/// 아직 갈 화면이 없어 누르는 느낌만 준다.
void _none() {}

enum HomeSort {
  near('가까운 순'),
  orders('주문많은 순'),
  favorites('찜 많은 순');

  const HomeSort(this.label);

  final String label;
}

/// 홈을 열면서 함께 띄울 시트. 가이드 목록에서 쓴다.
enum HomeSheet { place, sort }

typedef SampleStore = ({
  String name,
  String menus,
  int favorites,
  int orders,
  double meters,
  String dong,
  bool open,
  String photo,
});

typedef SampleReorder = ({
  String name,
  String summary,
  bool open,
  String photo,
});

/// 위치 버튼에 그대로 보이는 글자라 주소와 같은 자리에 넣는다.
const currentPlace = '현재위치 사용 중';

/// 저장한 주소. 최대 5개이고 별칭은 없다.
const samplePlaces = [
  '서울 서대문구 연세로5다길 22',
  '경기 성남시 분당구 판교역로 146번길 20',
  '서울 중구 무교로 16',
  '서울 종로구 세종대로 175',
  '서울 마포구 양화로 45',
];

const sampleStores = <SampleStore>[
  (
    name: '힘이나는커피생활 무교점',
    menus: '아메리카노, 요거트, 쿠키',
    favorites: 28,
    orders: 34,
    meters: 58,
    dong: '중구 무교동',
    open: false,
    photo: 'coffee_iced',
  ),
  (
    name: '고래커피 시청점',
    menus: '카페라떼, 콜드브루, 스콘',
    favorites: 112,
    orders: 87,
    meters: 240,
    dong: '중구 태평로1가',
    open: true,
    photo: 'coffee_latte',
  ),
  (
    name: '초록찻집 을지로점',
    menus: '레몬티, 자몽티, 마들렌',
    favorites: 9,
    orders: 156,
    meters: 420,
    dong: '중구 을지로1가',
    open: true,
    photo: 'fruit_tea',
  ),
  (
    name: '달빛로스터스 광화문점',
    menus: '크림라떼, 아메리카노, 휘낭시에',
    favorites: 64,
    orders: 203,
    meters: 610,
    dong: '종로구 세종로',
    open: true,
    photo: 'coffee_cream',
  ),
  (
    name: '파도에스프레소 명동점',
    menus: '에스프레소, 콘파냐, 티라미수',
    favorites: 231,
    orders: 98,
    meters: 980,
    dong: '중구 명동1가',
    open: false,
    photo: 'coffee_iced',
  ),
  (
    name: '모퉁이커피 서촌점',
    menus: '바닐라라떼, 아이스티, 베이글',
    favorites: 77,
    orders: 45,
    meters: 1300,
    dong: '종로구 통의동',
    open: true,
    photo: 'coffee_latte',
  ),
  (
    name: '하루한잔 충정로점',
    menus: '복숭아티, 유자차, 카스텔라',
    favorites: 143,
    orders: 312,
    meters: 1900,
    dong: '서대문구 충정로3가',
    open: true,
    photo: 'fruit_tea',
  ),
  (
    name: '구름라떼 신촌점',
    menus: '구름라떼, 카페모카, 크로플',
    favorites: 35,
    orders: 128,
    meters: 3800,
    dong: '서대문구 창천동',
    open: true,
    photo: 'coffee_cream',
  ),
];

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
    this.place,
    this.places = const [],
    this.stores = sampleStores,
    this.sheet,
  });

  /// 기준 위치. 주소이거나 [currentPlace] 이고, 없으면 정한 적이 없는 상태다.
  final String? place;
  final List<String> places;
  final List<SampleStore> stores;
  final HomeSheet? sheet;

  @override
  State<HomeSampleScreen> createState() => _HomeSampleScreenState();
}

class _HomeSampleScreenState extends State<HomeSampleScreen> {
  late String? _place = widget.place;

  /// 직접 선택한 정렬. 없으면 기본값이다.
  HomeSort? _picked;
  bool _openOnly = false;
  Animation<double>? _entering;

  /// 기준 위치가 없으면 거리를 알 수 없어 주문많은 순이 기본이다.
  HomeSort get _sort =>
      _picked ?? (_place == null ? HomeSort.orders : HomeSort.near);

  List<SampleStore> get _stores {
    final list = [
      for (final s in widget.stores)
        if (s.open || !_openOnly) s,
    ];
    int near(SampleStore a, SampleStore b) => a.meters.compareTo(b.meters);
    int orders(SampleStore a, SampleStore b) => b.orders.compareTo(a.orders);
    int favorites(SampleStore a, SampleStore b) =>
        b.favorites.compareTo(a.favorites);
    int name(SampleStore a, SampleStore b) => a.name.compareTo(b.name);
    final by = switch (_sort) {
      HomeSort.near => [near],
      HomeSort.orders => [orders, favorites, name],
      HomeSort.favorites => [favorites, orders, name],
    };
    return list..sort(
      (a, b) =>
          by.map((f) => f(a, b)).firstWhere((v) => v != 0, orElse: () => 0),
    );
  }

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
          _openPlace();
        case HomeSheet.sort:
          _openSort();
      }
    });
  }

  @override
  void dispose() {
    _entering?.removeStatusListener(_openFirstSheet);
    super.dispose();
  }

  /// 위치를 정했으면 true.
  Future<bool> _openPlace() async {
    final place = await appNav.layerSheet<String>(
      _PlaceSheet(places: widget.places, selected: _place),
    );
    if (place == null || !mounted) return false;
    setState(() => _place = place);
    return true;
  }

  Future<void> _openSort() async {
    final sort = await appNav.layerSheet<HomeSort>(_SortSheet(_sort));
    if (sort == null || !mounted) return;
    // 위치가 없으면 가까운 순을 쓸 수 없다. 위치를 정하지 않고 닫으면 정렬은 그대로다.
    if (sort == HomeSort.near && _place == null && !await _openPlace()) return;
    if (mounted) setState(() => _picked = sort);
  }

  void _reset() => setState(() {
    _picked = null;
    _openOnly = false;
  });

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Material(
      color: AppColors.page,
      child: Column(
        children: [
          const _Header(),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [_search(), _reorders(), _nearby()],
              ),
            ),
          ),
          ColoredBox(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: BottomNav(
                items: const [
                  (icon: 'nav_home', label: '홈'),
                  (icon: 'nav_favorite', label: '찜'),
                  (icon: 'nav_orders', label: '주문내역'),
                  (icon: 'nav_my', label: '마이페이지'),
                ],
                index: 0,
                onChanged: (_) {},
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _search() => _Section(
    top: false,
    children: [
      Tappable(
        onTap: _none,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.only(left: 14),
          decoration: BoxDecoration(
            color: AppColors.page,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: KeepWordsText(
                  '매장명, 메뉴검색',
                  style: AppText.item.copyWith(color: AppColors.hint),
                ),
              ),
              const SizedBox.square(
                dimension: 44,
                child: Center(
                  child: AppIcon('search', size: 22, color: AppColors.ink),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      Tappable(
        onTap: _openPlace,
        // 시안의 선은 자리를 차지하지 않는다. Container 는 선만큼 안쪽으로 민다.
        child: DecoratedBox(
          decoration: _outline(12),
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
                    _place ?? '설정한 위치가 없습니다',
                    style: AppText.item,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 18),
      _filters(),
    ],
  );

  Widget _filters() {
    final sort = _FilterButton(
      _sort.label,
      onTap: _openSort,
      label: '정렬, ${_sort.label}',
      trailing: 'down',
    );
    final open = _FilterButton(
      '영업중',
      onTap: () => setState(() => _openOnly = !_openOnly),
      on: _openOnly,
    );
    final reset = _FilterButton('초기화', onTap: _reset, leading: 'reset');
    // 글자를 크게 쓰면 한 줄에 들어가지 않아 다음 줄로 넘긴다.
    return MediaQuery.textScalerOf(context).scale(14) > 17
        ? Wrap(spacing: 6, runSpacing: 6, children: [sort, open, reset])
        : Row(
            spacing: 6,
            children: [
              sort,
              Expanded(child: open),
              reset,
            ],
          );
  }

  Widget _reorders() => const _Section(
    side: 0,
    bottom: 21, // 카드의 누르는 칸이 시안보다 7 길다.
    children: [
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 22),
        child: _Title('나의 주문내역'),
      ),
      SizedBox(height: 18),
      _ReorderCards(sampleReorders),
    ],
  );

  Widget _nearby() {
    final stores = _stores;
    return _Section(
      border: false,
      bottom: 0,
      children: [
        _Title('주변 점포', count: stores.length),
        const SizedBox(height: 22),
        if (stores.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 40),
            child: EmptyView(
              icon: 'empty_store',
              title: widget.stores.isEmpty ? '주변 매장이 없습니다.' : '영업중인 매장이 없습니다.',
            ),
          ),
        for (final s in stores)
          Padding(
            key: ValueKey(s.name),
            padding: const EdgeInsets.only(bottom: 19),
            child: StoreTile(
              photo: SampleDrink(s.photo),
              name: s.name,
              menus: s.menus,
              favorites: s.favorites,
              orders: s.orders,
              distance: _place == null ? s.dong : distanceText(s.meters),
              closed: !s.open,
              onTap: _none,
            ),
          ),
      ],
    );
  }
}

BoxDecoration _outline(double radius) => BoxDecoration(
  color: Colors.white,
  border: Border.all(color: AppColors.soft),
  borderRadius: BorderRadius.circular(radius),
);

/// 고정된 머리줄. 로고는 시안처럼 장바구니를 뺀 너비의 가운데에 온다.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: AppColors.page)),
    ),
    child: const SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 6),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: 8),
                child: Center(child: PickupLogo.row()),
              ),
            ),
            CartButton(count: 4, onTap: _none),
          ],
        ),
      ),
    ),
  );
}

/// 흰 묶음. 묶음 사이에는 회색 바탕이 10 보인다.
class _Section extends StatelessWidget {
  const _Section({
    this.top = true,
    this.border = true,
    this.side = 22,
    this.bottom = 28,
    required this.children,
  });

  final bool top;

  /// 아래 선.
  final bool border;
  final double side;
  final double bottom;
  final List<Widget> children;

  static const _line = BorderSide(color: AppColors.tabLine);

  @override
  Widget build(BuildContext context) => Container(
    // 시안의 선은 여백 안에 그려진다. Container 는 선만큼 자리를 더하므로 뺀다.
    padding: EdgeInsets.fromLTRB(
      side,
      top ? 21 : 22,
      side,
      border ? bottom - 1 : bottom,
    ),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border(
        top: top ? _line : BorderSide.none,
        bottom: border ? _line : BorderSide.none,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text, {this.count});

  final String text;
  final int? count;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      header: true,
      child: Row(
        spacing: 6,
        children: [
          Flexible(child: KeepWordsText(text, style: AppText.headline)),
          if (count case final count?)
            Container(
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  '$count',
                  semanticsLabel: '$count곳',
                  style: AppText.itemName.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// 정렬 · 영업중 · 초기화. [on] 이 있으면 켜고 끄는 버튼이다.
class _FilterButton extends StatelessWidget {
  const _FilterButton(
    this.text, {
    required this.onTap,
    this.on,
    this.label,
    this.leading,
    this.trailing,
  });

  final String text;
  final VoidCallback onTap;
  final bool? on;
  final String? label;
  final String? leading;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final filled = on ?? false;
    return Tappable(
      onTap: onTap,
      selected: on,
      label: label,
      child: AnimatedContainer(
        duration: AppMotion.check,
        curve: AppMotion.curve,
        constraints: const BoxConstraints(minWidth: 106, minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: filled
            ? BoxDecoration(
                color: AppColors.primary,
                border: Border.all(color: AppColors.primary),
                borderRadius: BorderRadius.circular(8),
              )
            : _outline(8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (leading case final icon?) ...[
              AppIcon(icon, size: 16, color: AppColors.ink),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: KeepWordsText(
                text,
                style: AppText.itemSub.copyWith(
                  fontWeight: filled ? FontWeight.w600 : FontWeight.w500,
                  color: filled ? Colors.white : AppColors.ink,
                ),
              ),
            ),
            if (trailing case final icon?) ...[
              const SizedBox(width: 4),
              AppIcon(icon, size: 18, color: AppColors.ink),
            ],
          ],
        ),
      ),
    );
  }
}

/// 옆으로 넘기는 재주문 카드. 맨 앞 카드만 진하고 나머지는 시안처럼 흐리다.
class _ReorderCards extends StatefulWidget {
  const _ReorderCards(this.items);

  final List<SampleReorder> items;

  @override
  State<_ReorderCards> createState() => _ReorderCardsState();
}

class _ReorderCardsState extends State<_ReorderCards> {
  static const _gap = 18.0;
  static const _faded = 0.4;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final room = box.maxWidth - 44;
      // 시안 너비. 글자를 크게 쓰면 화면 너비까지 넓힌다.
      final width = (MediaQuery.textScalerOf(context).scale(15) / 15 * 253)
          .clamp(0.0, room);
      final step = width + _gap;
      return SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        physics: _CardSnap(step),
        // 마지막 카드도 맨 앞까지 온다.
        padding: EdgeInsets.only(left: 22, right: 22 + room - width),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: _gap,
          children: [
            for (final (i, item) in widget.items.indexed)
              AnimatedBuilder(
                animation: _scroll,
                builder: (_, child) {
                  final at = _scroll.hasClients ? _scroll.offset / step : 0.0;
                  final away = (i - at).abs().clamp(0.0, 1.0);
                  return Opacity(
                    opacity: 1 - (1 - _faded) * away,
                    child: child,
                  );
                },
                child: SizedBox(
                  width: width,
                  child: ReorderTile(
                    photo: SampleDrink(item.photo),
                    name: item.name,
                    summary: item.summary,
                    closed: !item.open,
                    onReorder: _none,
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// 놓으면 가까운 카드에 맞춰 멈춘다.
class _CardSnap extends ScrollPhysics {
  const _CardSnap(this.step, {super.parent});

  final double step;

  @override
  _CardSnap applyTo(ScrollPhysics? ancestor) =>
      _CardSnap(step, parent: buildParent(ancestor));

  @override
  bool get allowImplicitScrolling => false;

  @override
  Simulation? createBallisticSimulation(ScrollMetrics p, double velocity) {
    if (p.outOfRange) return super.createBallisticSimulation(p, velocity);
    final tolerance = toleranceFor(p);
    final push = velocity.abs() < tolerance.velocity ? 0 : velocity.sign / 2;
    final target = ((p.pixels / step + push).round() * step).clamp(
      p.minScrollExtent,
      p.maxScrollExtent,
    );
    return (target - p.pixels).abs() < tolerance.distance
        ? null
        : ScrollSpringSimulation(
            spring,
            p.pixels,
            target,
            velocity,
            tolerance: tolerance,
          );
  }
}

/// 위치 설정 시트(Figma 2094:2889 주소 없음 · 2094:2976 주소 있음).
class _PlaceSheet extends StatelessWidget {
  const _PlaceSheet({required this.places, required this.selected});

  final List<String> places;
  final String? selected;

  static const _guide = '선택한 위치에서 가까운 매장을 보여 줍니다.';

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: '위치 설정',
    // 수정 화면은 시안이 아직 없다.
    action: places.isEmpty ? null : const SmallButton.line('수정', onTap: _none),
    bottom: Row(
      spacing: 6,
      children: [
        Expanded(
          child: AppButton.look(
            '현재 위치 사용',
            ButtonLook.dark,
            onTap: () => appNav.close(currentPlace),
          ),
        ),
        Expanded(
          child: AppButton.look(
            '주소 검색',
            ButtonLook.active,
            onTap: appNav.close,
          ),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: places.isEmpty
              ? const EdgeInsets.symmetric(vertical: 42 - _trim)
              : const EdgeInsets.only(top: 24 - _trim),
          child: KeepWordsText(
            _guide,
            textAlign: places.isEmpty ? TextAlign.center : null,
            style: AppText.item.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.sub,
            ),
          ),
        ),
        for (final (i, place) in places.indexed)
          _PlaceRow(
            place,
            selected: place == selected,
            above: i == 0
                ? _Beside.text
                : places[i - 1] == selected
                ? _Beside.box
                : _Beside.row,
            below: i == places.length - 1
                ? _Beside.text
                : places[i + 1] == selected
                ? _Beside.box
                : _Beside.row,
            onTap: () => appNav.close(place),
          ),
        // 마지막 줄과 버튼 사이는 34 다. 줄이 가진 만큼을 뺀다.
        if (places.isNotEmpty) const SizedBox(height: 34 - 24 + _trim),
      ],
    ),
  );
}

/// 시안의 간격은 글자의 위아래 여백을 뺀 값이다. 15 크기 글자의 한쪽 여백.
const _trim = 6.0;

/// 주소 줄의 위나 아래에 있는 것. 누르지 않는 것, 다른 주소, 강조된 주소.
enum _Beside { text, row, box }

/// 줄 사이는 24 다. 빈 곳을 이웃한 줄과 겹치지 않게 나눠 누르는 칸으로 쓴다.
class _PlaceRow extends StatelessWidget {
  const _PlaceRow(
    this.place, {
    required this.selected,
    required this.above,
    required this.below,
    required this.onTap,
  });

  final String place;
  final bool selected;
  final _Beside above;
  final _Beside below;
  final VoidCallback onTap;

  /// 이웃이 다른 주소면 반씩 나누고, 아니면 이 줄이 모두 쓴다.
  static double _space(_Beside beside) => switch (beside) {
    _Beside.text => 24 - _trim * 2,
    _Beside.row => 12 - _trim,
    _Beside.box => 24 - _trim,
  };

  @override
  Widget build(BuildContext context) {
    final text = KeepWordsText(
      place,
      style: AppText.item.copyWith(
        color: selected ? AppColors.primary : AppColors.sub,
      ),
    );
    if (!selected) {
      return Tappable(
        onTap: onTap,
        selected: false,
        child: Padding(
          padding: EdgeInsets.only(top: _space(above), bottom: _space(below)),
          child: text,
        ),
      );
    }
    return Padding(
      // 이웃한 주소가 있으면 사이의 빈 곳은 그 줄이 쓴다.
      padding: EdgeInsets.only(
        top: above == _Beside.text ? 24 - _trim : 0,
        bottom: below == _Beside.text ? 24 - _trim : 0,
      ),
      child: Tappable(
        onTap: onTap,
        selected: true,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 24 - _trim,
          ),
          decoration: BoxDecoration(
            color: AppColors.page,
            borderRadius: BorderRadius.circular(18),
          ),
          child: text,
        ),
      ),
    );
  }
}

/// 정렬 방식 시트(Figma 2095:3478).
class _SortSheet extends StatelessWidget {
  const _SortSheet(this.selected);

  final HomeSort selected;

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: '정렬 방식',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final sort in HomeSort.values)
          Tappable(
            onTap: () => appNav.close(sort),
            selected: sort == selected,
            // 줄 시작 간격은 37 이다. 줄 사이 빈 곳을 반씩 나눠 누르는 칸으로 쓰고,
            // 첫 줄은 구분선까지 쓴다.
            child: Padding(
              padding: EdgeInsets.only(
                top: sort == HomeSort.values.first ? 24 - _trim : 7,
                bottom: sort == HomeSort.values.last ? 14 - _trim : 7,
              ),
              child: KeepWordsText(
                sort.label,
                style: sort == selected
                    ? AppText.itemName.copyWith(color: AppColors.primary)
                    : AppText.item,
              ),
            ),
          ),
      ],
    ),
  );
}
