import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/format.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/motion.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/top_nav.dart';
import '../drink.dart';
import '../place_sheet.dart';
import '../sample_menu.dart';
import '../sample_stores.dart';
import '../store_parts.dart';

/// 점포 카드를 누르면 그 점포의 매장 화면을 연다. 찜은 [book] 으로 앞의 화면과 맞춘다.
void openStore(PlaceBook book, SampleStore store) {
  // 돌아왔을 때 키보드가 다시 뜨지 않게 한다.
  FocusManager.instance.primaryFocus?.unfocus();
  appNav.push<void>(
    AppScreen.storeMain,
    args: BackScope(
      screen: AppScreen.storeMain,
      child: StoreSampleScreen(store: store, book: book),
    ),
  );
}

/// 매장(Figma 2100:3719). 모양은 시안, 동작과 문구는 명세(F-STRMAN · PL-STRMAI)를 따른다.
class StoreSampleScreen extends StatefulWidget {
  const StoreSampleScreen({super.key, this.store, this.book, this.open});

  /// 없으면 시안의 점포다.
  final SampleStore? store;

  /// 찜한 점포. 없으면 찜한 것이 없는 상태로 새로 만든다.
  final PlaceBook? book;

  /// 있으면 점포의 영업 상태 대신 쓴다. 거짓이면 준비중이다.
  final bool? open;

  @override
  State<StoreSampleScreen> createState() => _StoreSampleScreenState();
}

class _StoreSampleScreenState extends State<StoreSampleScreen>
    with SingleTickerProviderStateMixin {
  /// 고정된 탭 줄과 분류 제목 사이.
  static const _titleGap = 14.0;

  late final SampleStore _store = widget.store ?? sampleStores.first;
  late final bool _open = widget.open ?? _store.open;
  late final PlaceBook _book =
      widget.book ?? PlaceBook(null, const [], favorites: const []);

  final _scroll = ScrollController();
  final _titles = [for (final _ in sampleCategories) GlobalKey()];

  int _tab = 0;

  /// 탭을 눌러 이동하는 움직임. 그동안 지나가는 분류로 탭을 바꾸지 않는다(SMN-15).
  /// animateTo 는 움직이는 동안 누르기를 막아 다른 탭을 누를 수 없으므로 직접 움직인다.
  late final AnimationController _travel;
  double _from = 0;
  double _to = 0;

  /// 탭을 눌러 멈춘 자리. 다시 스크롤할 때까지 누른 탭을 유지한다(SMN-15).
  double? _rest;

  @override
  void initState() {
    super.initState();
    _travel = AnimationController(vsync: this, duration: AppMotion.travel)
      ..addListener(_step);
    _scroll.addListener(_follow);
  }

  @override
  void dispose() {
    _travel.dispose();
    _scroll.dispose();
    if (widget.book == null) _book.dispose();
    super.dispose();
  }

  /// 이 분류의 제목이 탭 줄 바로 아래에 오는 스크롤 자리. 위에 고정된 막대와 탭 줄은 이미 뺀 값이다.
  double _offsetOf(int tab) {
    final title = _titles[tab].currentContext!.findRenderObject()!;
    return RenderAbstractViewport.of(title).getOffsetToReveal(title, 0).offset -
        _titleGap;
  }

  void _follow() {
    if (_travel.isAnimating) return;
    final at = _scroll.offset;
    if (_rest case final rest? when (at - rest).abs() < 1) return;
    _rest = null;
    var tab = 0;
    if (at >= _scroll.position.maxScrollExtent - 1) {
      tab = _titles.length - 1;
    } else {
      while (tab + 1 < _titles.length && _offsetOf(tab + 1) <= at + 1) {
        tab++;
      }
    }
    if (tab != _tab) setState(() => _tab = tab);
  }

  void _step() => _scroll.jumpTo(
    _from + (_to - _from) * AppMotion.travelCurve.transform(_travel.value),
  );

  void _go(int tab) {
    setState(() => _tab = tab);
    _from = _scroll.offset;
    _to = _offsetOf(tab).clamp(0.0, _scroll.position.maxScrollExtent);
    _rest = _to;
    if (AppMotion.still(context)) {
      _scroll.jumpTo(_to);
    } else {
      _travel.forward(from: 0);
    }
  }

  /// 이동하는 중에 화면을 만지면 그 자리에서 멈춘다.
  void _stop() {
    if (!_travel.isAnimating) return;
    _travel.stop();
    _rest = _scroll.offset;
  }

  @override
  Widget build(BuildContext context) {
    final text = MediaQuery.textScalerOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: Colors.white,
        child: SafeArea(
          bottom: false,
          child: Listener(
            onPointerDown: (_) => _stop(),
            child: CustomScrollView(
              controller: _scroll,
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TopDelegate(
                    name: _store.name,
                    open: _open,
                    bar: max(54, text.scale(20) * 1.5),
                  ),
                ),
                SliverToBoxAdapter(child: _info()),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabsDelegate(
                    index: _tab,
                    onChanged: _go,
                    chip: max(40, text.scale(14) * 1.5 + 8),
                  ),
                ),
                SliverToBoxAdapter(child: _menus()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _info() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.fromLTRB(24, 25, 24, 0),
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
                  child: KeepWordsText(
                    _store.name,
                    style: AppText.popupTitle.copyWith(color: AppColors.ink),
                  ),
                ),
                if (!_open) const _ClosedMark(),
              ],
            ),
            const SizedBox(height: 7),
            const KeepWordsText(sampleIntro, style: AppText.itemSub),
            ListenableBuilder(
              listenable: _book,
              builder: (_, _) => _favorite(),
            ),
            const _Notice(sampleNotice),
          ],
        ),
      ),
      const ColoredBox(color: AppColors.page, child: SizedBox(height: 10)),
      // 탭 줄의 위 여백 8 을 더하면 시안의 32 다.
      Container(
        height: 24,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.tabLine)),
        ),
      ),
    ],
  );

  /// 주문수와 찜 수, [매장정보]와 [찜].
  Widget _favorite() {
    final on = _book.isFavorite(_store);
    final count = comma(_book.favoriteCount(_store));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            Text('주문수 : ${comma(_store.orders)}', style: AppText.itemSub),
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
            spacing: 6,
            children: [
              const Expanded(
                child: _InfoButton('map_large', '매장정보', onTap: noop),
              ),
              Expanded(
                child: _InfoButton(
                  'fav_large',
                  '찜',
                  on: on,
                  onTap: () => _book.toggleFavorite(_store),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _menus() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, (name, menus)) in sampleCategories.indexed)
        Padding(
          // 메뉴 카드는 시안보다 아래가 6 짧아 간격에 6 을 더한다.
          padding: EdgeInsets.fromLTRB(22, i == 0 ? _titleGap : 22, 22, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                key: _titles[i],
                header: true,
                child: KeepWordsText(name, style: AppText.headline),
              ),
              const SizedBox(height: 18),
              for (final (i, m) in menus.indexed) ...[
                if (i > 0) const SizedBox(height: 16),
                PriceTile(
                  photo: SampleDrink(m.photo),
                  name: m.name,
                  description: m.description,
                  price: m.price,
                  originalPrice: m.original,
                  badges: m.badges,
                  soldOut: m.soldOut,
                  onTap: noop,
                ),
              ],
            ],
          ),
        ),
      const SizedBox(height: 22),
      const ColoredBox(color: AppColors.page, child: SizedBox(height: 1)),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 22),
        child: AppFooter(
          links: [
            ('회사정보', noop),
            ('이용약관', noop),
            ('이용안내', noop),
            ('개인정보처리방침', noop),
          ],
        ),
      ),
      SizedBox(height: MediaQuery.paddingOf(context).bottom),
    ],
  );
}

/// 점포명 옆의 「준비중」. 시안에 없어 뱃지 크기로 그린다.
class _ClosedMark extends StatelessWidget {
  const _ClosedMark();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
    decoration: BoxDecoration(
      color: AppColors.page,
      borderRadius: BorderRadius.circular(100),
    ),
    child: Text(
      '준비중',
      style: AppText.itemSub.copyWith(
        fontSize: 12,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// [매장정보]와 [찜]. 높이 40 이고 누르는 칸은 44 다. [on] 이 있으면 켜고 끄는 버튼이다.
class _InfoButton extends StatelessWidget {
  const _InfoButton(this.icon, this.text, {required this.onTap, this.on});

  final String icon;
  final String text;
  final VoidCallback onTap;
  final bool? on;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    selected: on,
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 2),
      decoration: outlineBox(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 4,
        children: [
          Bump(
            value: on ?? false,
            enabled: on ?? false,
            child: AppIcon(
              icon,
              size: 18,
              color: on ?? false ? AppColors.primary : AppColors.mark,
            ),
          ),
          Flexible(
            child: KeepWordsText(
              text,
              style: AppText.itemSub.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 오늘의 공지. 두 줄까지 보이고 누르면 점포 정보로 간다(SMN-07). 가이드에는 갈 화면이 없다.
class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: noop,
    child: Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 19),
      child: Row(
        spacing: 14,
        children: [
          Expanded(
            child: KeepWordsText(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.itemSub.copyWith(height: 1.4),
            ),
          ),
          const AppIcon('next', size: 14, color: AppColors.sub),
        ],
      ),
    ),
  );
}

/// 매장 사진. 올리면 점포명과 장바구니만 있는 막대로 바뀌어 위에 고정된다(SMN-08).
class _TopDelegate extends SliverPersistentHeaderDelegate {
  const _TopDelegate({
    required this.name,
    required this.open,
    required this.bar,
  });

  final String name;
  final bool open;

  /// 막대 높이.
  final double bar;

  @override
  double get maxExtent => 369;

  @override
  double get minExtent => bar;

  @override
  bool shouldRebuild(_TopDelegate old) =>
      name != old.name || open != old.open || bar != old.bar;

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) {
    final folded = shrink >= maxExtent - minExtent - 0.5;
    return ClipRect(
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: -shrink,
            height: maxExtent,
            child: ExcludeSemantics(
              excluding: folded,
              child: Stack(
                children: [
                  const Positioned.fill(child: _Photos()),
                  if (!open) const _ClosedBand(),
                ],
              ),
            ),
          ),
          // 준비중 띠보다 위에 있어 늘 누를 수 있다.
          _Shown(
            when: !folded,
            child: const Stack(
              children: [
                Positioned(left: 18, top: 8, child: _RoundBack()),
                Positioned(
                  right: 21,
                  top: 11,
                  child: CartButton.round(count: 4, onTap: noop),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: _Shown(
              when: folded,
              child: SizedBox(
                height: bar,
                child: TopNav(
                  title: name,
                  onBack: appNav.back,
                  cartCount: 4,
                  onCart: noop,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 부드럽게 나타나고 사라진다. 안 보이면 눌리지 않고 낭독기도 읽지 않는다.
class _Shown extends StatelessWidget {
  const _Shown({required this.when, required this.child});

  final bool when;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !when,
    child: ExcludeSemantics(
      excluding: !when,
      child: AnimatedOpacity(
        opacity: when ? 1 : 0,
        duration: AppMotion.check,
        curve: AppMotion.curve,
        child: child,
      ),
    ),
  );
}

/// 사진 위의 둥근 ←. 원은 36 이고 누르는 칸은 44 다.
class _RoundBack extends StatelessWidget {
  const _RoundBack();

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: appNav.back,
    label: '뒤로가기',
    scale: 0.9,
    child: const SizedBox.square(
      dimension: 44,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(
            dimension: 36,
            child: Center(
              child: AppIcon('back', size: 19, color: AppColors.ink),
            ),
          ),
        ),
      ),
    ),
  );
}

/// 준비중이면 사진 위에 겹치는 띠. 글은 ← 와 장바구니 사이에서 줄을 바꾼다.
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

/// 옆으로 넘기는 매장 사진과 「1 / 5」. 한 장이면 번호가 없다(SMN-12).
class _Photos extends StatefulWidget {
  const _Photos();

  @override
  State<_Photos> createState() => _PhotosState();
}

class _PhotosState extends State<_Photos> {
  static const _count = 5;
  final _pages = PageController();
  int _at = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  String _say(int page) => '$_count장 중 ${page + 1}번째';

  VoidCallback? _to(int page) =>
      page < 0 || page >= _count ? null : () => _pages.jumpToPage(page);

  @override
  Widget build(BuildContext context) {
    final next = _to(_at + 1);
    final before = _to(_at - 1);
    return Semantics(
      container: true,
      image: true,
      label: '매장 사진',
      value: _say(_at),
      increasedValue: next == null ? null : _say(_at + 1),
      decreasedValue: before == null ? null : _say(_at - 1),
      onIncrease: next,
      onDecrease: before,
      child: ExcludeSemantics(
        child: Stack(
          children: [
            PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _at = i),
              children: [
                for (final (x, y, zoom) in samplePhotos)
                  ClipRect(
                    child: Transform.scale(
                      scale: zoom,
                      alignment: Alignment(x, y),
                      child: Image.asset(
                        'assets/design/store.jpg',
                        fit: BoxFit.cover,
                        alignment: Alignment(x, y),
                      ),
                    ),
                  ),
              ],
            ),
            Positioned(right: 24, bottom: 12, child: _PhotoCount(_at + 1)),
          ],
        ),
      ),
    );
  }
}

class _PhotoCount extends StatelessWidget {
  const _PhotoCount(this.at);

  final int at;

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
            const TextSpan(
              text: '${_PhotosState._count}',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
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

/// 분류 탭 줄. 위쪽 막대에 닿으면 그 아래에 고정된다(SMN-15).
class _TabsDelegate extends SliverPersistentHeaderDelegate {
  const _TabsDelegate({
    required this.index,
    required this.onChanged,
    required this.chip,
  });

  final int index;
  final ValueChanged<int> onChanged;

  /// 탭 하나의 높이. 누르는 칸은 위아래로 2씩 크다.
  final double chip;

  @override
  double get maxExtent => chip + 20;

  @override
  double get minExtent => maxExtent;

  @override
  bool shouldRebuild(_TabsDelegate old) =>
      index != old.index || chip != old.chip;

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) =>
      AnimatedContainer(
        duration: AppMotion.check,
        curve: AppMotion.curve,
        color: Colors.white,
        // 선은 자리를 차지하지 않는다.
        foregroundDecoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: AppColors.tabLine.withValues(
                alpha: overlaps || shrink > 0 ? 1 : 0,
              ),
            ),
          ),
        ),
        child: _Tabs(index: index, onChanged: onChanged, chip: chip),
      );
}

class _Tabs extends StatefulWidget {
  const _Tabs({
    required this.index,
    required this.onChanged,
    required this.chip,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final double chip;

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  final _scroll = ScrollController();
  final _keys = [for (final _ in sampleCategories) GlobalKey()];

  @override
  void didUpdateWidget(_Tabs old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// 선택한 탭이 가려져 있으면 보이는 데까지만 옮긴다.
  void _reveal() {
    if (!mounted) return;
    final tab = _keys[widget.index].currentContext!.findRenderObject()!;
    final viewport = RenderAbstractViewport.of(tab);
    final left = viewport.getOffsetToReveal(tab, 0).offset - 22;
    final right = viewport.getOffsetToReveal(tab, 1).offset + 22;
    final p = _scroll.position;
    final to = (p.pixels < right ? right : p.pixels)
        .clamp(double.negativeInfinity, left)
        .clamp(p.minScrollExtent, p.maxScrollExtent);
    if ((to - p.pixels).abs() < 0.5) return;
    if (AppMotion.still(context)) {
      p.jumpTo(to);
    } else {
      p.animateTo(to, duration: AppMotion.tab, curve: AppMotion.curve);
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: _scroll,
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
    child: Row(
      spacing: 6,
      children: [
        for (final (i, (name, _)) in sampleCategories.indexed)
          Tappable(
            key: _keys[i],
            onTap: () => widget.onChanged(i),
            selected: i == widget.index,
            child: _Chip(name, on: i == widget.index, height: widget.chip),
          ),
      ],
    ),
  );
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
