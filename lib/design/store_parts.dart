import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../navigation/app_nav.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_theme.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/keep_words.dart';
import '../widgets/layer_sheet.dart';
import '../widgets/motion.dart';

// 홈 · 주소검색 · 검색하기 · 즐겨찾기 시안이 함께 쓰는 조각.

/// 아직 갈 화면이 없어 누르는 느낌만 준다.
void noop() {}

/// 시안의 간격은 글자의 위아래 여백을 뺀 값이다. 15 크기 글자의 한쪽 여백.
const itemTrim = 6.0;

BoxDecoration outlineBox(double radius) => BoxDecoration(
  color: Colors.white,
  border: Border.all(color: AppColors.soft),
  borderRadius: BorderRadius.circular(radius),
);

/// 위의 머리줄과 아래 메뉴는 고정하고 가운데만 스크롤한다. 묶음 사이에는 회색이 10 보인다.
/// 키보드가 뜨면 하단 메뉴를 숨기고 스크롤 칸이 키보드 위에서 끝난다.
class SampleFrame extends StatelessWidget {
  const SampleFrame({
    super.key,
    required this.header,
    this.sections = const [],
    this.body,
    this.controller,
    this.nav,
  });

  final Widget header;
  final List<Widget> sections;

  /// 가운데를 직접 만들 때 [sections] 대신 넣는다.
  final Widget? body;
  final ScrollController? controller;
  final Widget? nav;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: Colors.white,
        child: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: AppColors.page)),
              ),
              child: SafeArea(bottom: false, child: header),
            ),
            Expanded(
              child:
                  body ??
                  SingleChildScrollView(
                    controller: controller,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: SampleSections(sections, safeBottom: nav == null),
                  ),
            ),
            if (keyboard > 0) SizedBox(height: keyboard) else ?nav,
          ],
        ),
      ),
    );
  }
}

/// 위에서 아래로 놓은 묶음. 사이에 회색이 10 보인다.
class SampleSections extends StatelessWidget {
  const SampleSections(this.sections, {super.key, this.safeBottom = true});

  final List<Widget> sections;

  /// 끝에 기기의 아래 안전 영역만큼 자리를 더한다.
  final bool safeBottom;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, section) in sections.indexed) ...[
        if (i > 0)
          const ColoredBox(color: AppColors.page, child: SizedBox(height: 10)),
        section,
      ],
      if (safeBottom) SizedBox(height: MediaQuery.paddingOf(context).bottom),
    ],
  );
}

/// 하단 메뉴 네 칸. [onTab] 이 없으면 눌러도 이동하지 않는다.
class SampleNav extends StatelessWidget {
  const SampleNav({super.key, required this.index, this.onTab});

  final int index;
  final ValueChanged<int>? onTab;

  @override
  Widget build(BuildContext context) => BottomNav(
    items: const [
      (icon: 'nav_home', label: '홈'),
      (icon: 'nav_favorite', label: '찜'),
      (icon: 'nav_orders', label: '주문내역'),
      (icon: 'nav_my', label: '마이페이지'),
    ],
    index: index,
    onChanged: onTab ?? (_) {},
  );
}

/// 화면 아래에 붙는 버튼 자리. 명세에만 있어 고정된 막대의 선과 여백은 시안에 없다.
class SampleBottomBar extends StatelessWidget {
  const SampleBottomBar(this.button, {super.key});

  final Widget button;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(
      22,
      11,
      22,
      max(12, MediaQuery.paddingOf(context).bottom),
    ),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: AppColors.tabLine)),
    ),
    child: button,
  );
}

/// 흰 묶음. 묶음 사이에는 회색 바탕이 10 보인다.
class StoreSection extends StatelessWidget {
  const StoreSection({
    super.key,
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

/// 묶음 제목과 개수. 개수가 바뀌면 낭독기가 알린다.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.count});

  final String text;
  final int? count;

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
  });

  final TextEditingController controller;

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
    return Tappable(
      onTap: onTap,
      selected: on,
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
  }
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
  });

  final double width;
  final double gap;
  final int count;
  final Widget Function(int index, double width) builder;

  @override
  State<SnapCards> createState() => _SnapCardsState();
}

class _SnapCardsState extends State<SnapCards> {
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
      final gap = widget.gap;
      final room = box.maxWidth - 44;
      final width =
          (MediaQuery.textScalerOf(context).scale(15) / 15 * widget.width)
              .clamp(0.0, room);
      final step = width + gap;
      // 한 번에 온전히 들어가는 카드 수.
      final front = ((room + gap) / step).floor().clamp(1, 9);
      return SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        physics: _CardSnap(step),
        // 마지막 카드도 카드 자리에 맞춰 멈춘다.
        padding: EdgeInsets.only(
          left: 22,
          right: 22 + room - step * front + gap,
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
                child: SizedBox(width: width, child: widget.builder(i, width)),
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
