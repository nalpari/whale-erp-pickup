import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../navigation/app_nav.dart';
import 'app_icon.dart';
import 'app_theme.dart';
import 'badges.dart';
import 'empty_view.dart';
import 'keep_words.dart';
import 'layer_sheet.dart';
import 'motion.dart';

// 홈 · 주소검색 · 검색하기 · 즐겨찾기가 함께 쓰는 조각(Figma 홈 13:1052 · 주소검색 14:2282).

/// 시안의 간격은 글자의 위아래 여백을 뺀 값이다. 15 크기 글자의 한쪽 여백.
const itemTrim = 6.0;

BoxDecoration outlineBox(double radius) => BoxDecoration(
  color: Colors.white,
  border: Border.all(color: AppColors.soft),
  borderRadius: BorderRadius.circular(radius),
);

/// 흰 묶음. 묶음 사이에는 회색 바탕이 10 보인다.
class StoreSection extends StatelessWidget {
  const StoreSection({
    super.key,
    this.top = true,
    this.border = true,
    this.side = AppSpace.edge,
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

/// 묶음 제목과 개수. 개수가 바뀌면 낭독기가 알린다.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.count, this.capped = false});

  final String text;
  final int? count;

  /// 개수가 99를 넘으면 「99+」(검색하기, F-STRSCH).
  final bool capped;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      header: true,
      liveRegion: count != null,
      child: Row(
        spacing: 6,
        children: [
          Flexible(child: KeepWordsText(text, style: AppText.headline)),
          if (count case final count?)
            SectionCount(count, unit: '곳', capped: capped),
        ],
      ),
    ),
  );
}

/// 검색칸 모양. 홈에서는 누르는 칸이고 다른 화면에서는 [SearchInput] 이 쓴다.
class SearchLook extends StatelessWidget {
  const SearchLook({
    super.key,
    required this.child,
    this.strong = false,
    this.onSearch,
  });

  final Widget child;

  /// 흰 바탕에 파란 테두리(주소검색).
  final bool strong;

  /// 있으면 돋보기를 누를 수 있다.
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) {
    final icon = SizedBox.square(
      dimension: 44,
      child: Center(
        child: AppIcon(
          'search',
          size: 22,
          color: strong ? AppColors.primary : AppColors.ink,
        ),
      ),
    );
    final radius = BorderRadius.circular(12);
    return AnimatedContainer(
      duration: AppMotion.field,
      curve: AppMotion.curve,
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.only(left: 14),
      decoration: BoxDecoration(
        color: strong ? Colors.white : AppColors.page,
        borderRadius: radius,
      ),
      // 시안의 선은 자리를 차지하지 않는다.
      foregroundDecoration: BoxDecoration(
        border: Border.all(
          width: 2,
          color: strong
              ? AppColors.primary
              : AppColors.primary.withValues(alpha: 0),
        ),
        borderRadius: radius,
      ),
      child: Row(
        children: [
          Expanded(child: child),
          if (onSearch == null)
            icon
          else
            Tappable(onTap: onSearch, label: '검색', scale: 0.9, child: icon),
        ],
      ),
    );
  }
}

/// 글자를 넣는 검색칸. 키보드의 [검색]이나 돋보기를 누르면 [onSearch] 를 부르고 키보드를 내린다.
class SearchInput extends StatefulWidget {
  const SearchInput({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.onSearch,
    this.onChanged,
    this.outlined = false,
    this.autofocus = false,
    this.maxLength,
  });

  final TextEditingController controller;

  /// 넣을 수 있는 글자 수. 넘으면 더 들어가지 않는다.
  final int? maxLength;

  /// 화면 낭독기가 읽는 이름.
  final String label;
  final String hint;
  final VoidCallback onSearch;
  final ValueChanged<String>? onChanged;

  /// 글자가 있거나 입력 중이면 파란 테두리를 보인다.
  final bool outlined;
  final bool autofocus;

  @override
  State<SearchInput> createState() => _SearchInputState();
}

class _SearchInputState extends State<SearchInput> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _search() {
    _focus.unfocus();
    widget.onSearch();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_focus, widget.controller]),
    builder: (context, input) => SearchLook(
      strong:
          widget.outlined &&
          (_focus.hasFocus || widget.controller.text.isNotEmpty),
      onSearch: _search,
      child: input!,
    ),
    child: Semantics(
      label: widget.label,
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        autofocus: widget.autofocus,
        autocorrect: false,
        textInputAction: TextInputAction.search,
        // 낭독기도 글자 수 제한을 알도록 maxLength 로 넘긴다. 글자 수 표시는 보이지 않는다.
        maxLength: widget.maxLength,
        buildCounter: (
          _, {
          required currentLength,
          required isFocused,
          maxLength,
        }) => null,
        onChanged: widget.onChanged,
        onSubmitted: (_) => widget.onSearch(),
        cursorColor: AppColors.primary,
        style: AppText.item,
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          hintText: widget.hint,
          hintMaxLines: 1,
          hintStyle: AppText.item.copyWith(color: AppColors.hint),
        ),
      ),
    ),
  );
}

/// 「검색 결과 6건」 줄. 개수가 바뀌면 낭독기가 알린다.
class ResultCount extends StatelessWidget {
  const ResultCount(this.count, this.unit, {super.key});

  final int count;
  final String unit;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    liveRegion: true,
    child: LinedTitle(
      TextSpan(
        children: [
          const TextSpan(text: '검색 결과 '),
          TextSpan(
            text: '$count',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          TextSpan(text: unit),
        ],
      ),
    ),
  );
}

/// 아래에 선이 있는 한 줄 제목.
class LinedTitle extends StatelessWidget {
  const LinedTitle(this.text, {super.key});

  final InlineSpan text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(bottom: 11),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.rowLine)),
    ),
    child: KeepWordsText.rich(text, style: AppText.item),
  );
}

/// 정렬 · 영업중 · 초기화 줄.
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    required this.sort,
    required this.onSort,
    required this.openOnly,
    required this.onOpenOnly,
    required this.onReset,
  });

  final String sort;
  final VoidCallback onSort;
  final bool openOnly;
  final VoidCallback onOpenOnly;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      _FilterButton(sort, onTap: onSort, label: '정렬, $sort', trailing: 'down'),
      _FilterButton('영업중', onTap: onOpenOnly, on: openOnly),
      _FilterButton('초기화', onTap: onReset, leading: 'reset'),
    ];
    final text = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        // 가장 긴 단어(네 글자, 52)와 화살표가 한 칸에 들어가지 않으면 위아래로 놓는다.
        // 지금 정렬 이름과 관계없이 정해 정렬을 바꿔도 모양이 그대로다.
        final beside =
            text.scale(52) + _FilterButton.extra <= (box.maxWidth - 12) / 3;
        // 어느 쪽이든 세 칸의 너비와 높이는 서로 같다.
        return IntrinsicHeight(
          child: Flex(
            direction: beside ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [for (final b in buttons) Expanded(child: b)],
          ),
        );
      },
    );
  }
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

  /// 화살표(18)와 앞의 간격(4), 양쪽 여백(4)과 테두리(1).
  static const extra = 32.0;

  @override
  Widget build(BuildContext context) {
    final filled = on ?? false;
    final button = Tappable(
      onTap: onTap,
      label: label,
      child: AnimatedContainer(
        duration: AppMotion.check,
        curve: AppMotion.curve,
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.all(4),
        decoration: filled
            ? BoxDecoration(
                color: AppColors.primary,
                border: Border.all(color: AppColors.primary),
                borderRadius: BorderRadius.circular(8),
              )
            : outlineBox(8),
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
                textAlign: TextAlign.center,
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
    if (on == null) return button;
    // 이름 「영업중」과 켜짐 · 꺼짐을 한 번에 읽는다.
    return MergeSemantics(
      child: Semantics(toggled: on, child: button),
    );
  }
}

/// 정렬 방식 시트(Figma 2095:3478)를 띄운다. 선택하지 않고 닫으면 null 이다.
Future<T?> openSortSheet<T>(Map<T, String> options, T selected) =>
    appNav.layerSheet<T>(_SortSheet(options, selected));

class _SortSheet<T> extends StatelessWidget {
  const _SortSheet(this.options, this.selected);

  final Map<T, String> options;
  final T selected;

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: '정렬 방식',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: sort, value: label) in options.entries)
          Tappable(
            onTap: () => appNav.close(sort),
            selected: sort == selected,
            // 줄 시작 간격은 37 이다. 줄 사이 빈 곳을 반씩 나눠 누르는 칸으로 쓰고,
            // 첫 줄은 구분선까지 쓴다.
            child: Padding(
              padding: EdgeInsets.only(
                top: sort == options.keys.first ? 24 - itemTrim : 7,
                bottom: sort == options.keys.last ? 14 - itemTrim : 7,
              ),
              child: KeepWordsText(
                label,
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

/// 묶음 안의 결과 없음. 바뀌면 낭독기가 알린다.
class EmptyStores extends StatelessWidget {
  const EmptyStores(
    this.title, {
    super.key,
    this.icon = 'empty_store',
    this.message,
    this.padding = const EdgeInsets.only(top: 18, bottom: 40),
  });

  final String title;
  final String icon;
  final String? message;
  final EdgeInsets padding;

  static const none = '검색결과가 없습니다.';
  static const closed = '영업중인 매장이 없습니다.';

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: MergeSemantics(
      child: Semantics(
        liveRegion: true,
        child: EmptyView(icon: icon, title: title, message: message),
      ),
    ),
  );
}

/// 주소 줄의 위나 아래에 있는 것. 누르지 않는 것, 다른 주소, 강조된 주소.
enum PlaceBeside { text, row, box }

/// 줄 사이는 24 다. 빈 곳을 이웃한 줄과 겹치지 않게 나눠 누르는 칸으로 쓴다.
class PlaceRow extends StatelessWidget {
  const PlaceRow(
    this.place, {
    super.key,
    required this.selected,
    required this.above,
    required this.below,
    required this.onTap,
  });

  final String place;
  final bool selected;
  final PlaceBeside above;
  final PlaceBeside below;
  final VoidCallback onTap;

  /// 이웃이 다른 주소면 반씩 나누고, 아니면 이 줄이 모두 쓴다.
  static double _space(PlaceBeside beside) => switch (beside) {
    PlaceBeside.text => 24 - itemTrim * 2,
    PlaceBeside.row => 12 - itemTrim,
    PlaceBeside.box => 24 - itemTrim,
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
        top: above == PlaceBeside.text ? 24 - itemTrim : 0,
        bottom: below == PlaceBeside.text ? 24 - itemTrim : 0,
      ),
      child: Tappable(
        onTap: onTap,
        selected: true,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 24 - itemTrim,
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

/// 주소검색의 굵은 줄과 회색 줄(검색 예시 · 결과). 마지막 줄에는 아래 선이 없다.
class AddressRow extends StatelessWidget {
  const AddressRow(this.title, this.text, {super.key, required this.last});

  final String title;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(0, 16, 24, 16),
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: AppColors.rowLine)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KeepWordsText(title, style: AppText.itemName),
        KeepWordsText(text, style: AppText.itemSub),
      ],
    ),
  );
}

/// 옆으로 넘기는 카드. 온전히 들어가는 카드만 진하고 나머지는 시안처럼 흐리다.
/// [width] 는 시안 너비다. 글자를 크게 쓰면 화면 너비까지 넓힌다.
class SnapCards extends StatefulWidget {
  const SnapCards({
    super.key,
    required this.width,
    required this.gap,
    required this.count,
    required this.builder,
    this.far,
  });

  final double width;
  final double gap;
  final int count;
  final Widget Function(int index, double width) builder;

  /// 아직 화면 가까이 오지 않은 카드. 크기는 [builder] 와 같고 사진만 받지 않는다.
  /// 한번 가까이 온 카드는 [builder] 로 바꾼 뒤 되돌리지 않는다.
  final Widget Function(int index, double width)? far;

  @override
  State<SnapCards> createState() => _SnapCardsState();
}

class _SnapCardsState extends State<SnapCards> {
  static const _faded = 0.4;
  final _scroll = ScrollController();

  /// 한 칸 너비와 한 번에 보이는 카드 수(build 에서 정한다).
  var _step = 1.0;
  var _front = 1;

  /// 가까이 온 마지막 카드. 보이는 카드 뒤 두 장까지 미리 [SnapCards.builder] 로 만든다.
  var _reach = 0;

  int get _near =>
      (_scroll.hasClients ? _scroll.offset / _step : 0.0).ceil() + _front + 1;

  void _onScroll() {
    if (_near > _reach) setState(() => _reach = _near);
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final gap = widget.gap;
      final room = box.maxWidth - 44;
      final width =
          (MediaQuery.textScalerOf(context).scale(15) / 15 * widget.width)
              .clamp(0.0, room);
      final step = width + gap;
      // 한 번에 온전히 들어가는 카드 수.
      final front = ((room + gap) / step).floor().clamp(1, 9);
      _step = step;
      _front = front;
      final reach = math.max(_reach, _near);
      return SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        physics: _CardSnap(step),
        // 마지막 카드도 카드 자리에 맞춰 멈춘다.
        padding: EdgeInsets.only(
          left: AppSpace.edge,
          right: AppSpace.edge + room - step * front + gap,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gap,
          children: [
            for (var i = 0; i < widget.count; i++)
              AnimatedBuilder(
                animation: _scroll,
                builder: (_, child) {
                  final at = _scroll.hasClients ? _scroll.offset / step : 0.0;
                  final away = (i < at ? at - i : i - at - front + 1).clamp(
                    0.0,
                    1.0,
                  );
                  return Opacity(
                    opacity: 1 - (1 - _faded) * away,
                    child: child,
                  );
                },
                child: SizedBox(
                  width: width,
                  child: i <= reach || widget.far == null
                      ? widget.builder(i, width)
                      : widget.far!(i, width),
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

  /// 키보드 · 낭독기로 화면 밖 카드에 옮겨 가면 그 카드가 보이도록 스크롤한다.
  @override
  bool get allowImplicitScrolling => true;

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

/// 화면 아래에 붙는 버튼 자리. 명세에만 있어 고정된 막대의 선과 여백은 시안에 없다.
/// 아래 여백은 12 이고, 기기의 아래 안전 영역이 더 크면 그만큼이다.
class BottomBar extends StatelessWidget {
  const BottomBar(this.button, {super.key});

  final Widget button;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpace.edge,
        11,
        AppSpace.edge,
        math.max(12, MediaQuery.paddingOf(context).bottom),
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.tabLine)),
      ),
      child: button,
    );
  }
}

/// 아이콘과 글자가 있는 테두리 버튼. 높이 40 이고 누르는 칸은 44 다. [on] 이 있으면 켜고 끄는 버튼이다.
class InfoButton extends StatelessWidget {
  const InfoButton(
    this.icon,
    this.text, {
    super.key,
    required this.onTap,
    this.on,
    this.iconSize = 18,
    this.iconColor = AppColors.mark,
  });

  final String icon;
  final String text;
  final VoidCallback onTap;
  final bool? on;
  final double iconSize;

  /// null 이면 아이콘 원본 색이다.
  final Color? iconColor;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    toggled: on,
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
              size: iconSize,
              color: on ?? false ? AppColors.primary : iconColor,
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
