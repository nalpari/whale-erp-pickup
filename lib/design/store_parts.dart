import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../navigation/app_nav.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_theme.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/store_list.dart' show outlineBox;

export '../widgets/store_list.dart';

// 홈 · 주소검색 · 검색하기 · 즐겨찾기 시안이 함께 쓰는 조각. 실제 화면도 쓰는 것은 `lib/widgets/store_list.dart` 에 있다.

/// 아직 갈 화면이 없어 누르는 느낌만 준다.
void noop() {}

/// 입력한 값이 있을 때 나가도 되는지 묻는다(NAV-13). 실제 화면과 같은 팝업이다.
Future<bool> askLeave() => appNav.confirmLeave();

/// 위의 머리줄과 아래 메뉴는 고정하고 가운데만 스크롤한다. 묶음 사이에는 회색이 10 보인다.
/// 키보드가 뜨면 하단 메뉴를 숨기고 스크롤 칸이 키보드 위에서 끝난다.
class SampleFrame extends StatelessWidget {
  const SampleFrame({
    super.key,
    required this.header,
    this.line = true,
    this.sections = const [],
    this.body,
    this.controller,
    this.nav,
  });

  final Widget header;

  /// 머리줄 아래 옅은 선.
  final bool line;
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
              decoration: BoxDecoration(
                color: Colors.white,
                border: line
                    ? const Border(bottom: BorderSide(color: AppColors.page))
                    : null,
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
      AppSpace.edge,
      11,
      AppSpace.edge,
      max(12, MediaQuery.paddingOf(context).bottom),
    ),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: AppColors.tabLine)),
    ),
    child: button,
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
