import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';

/// 누르기 · 상태 전환 애니메이션의 시간과 곡선. 모두 여기서만 바꾼다.
abstract final class AppMotion {
  static const press = Duration(milliseconds: 120);
  static const check = Duration(milliseconds: 150);
  static const toggle = Duration(milliseconds: 200);
  static const tab = Duration(milliseconds: 220);
  static const menu = Duration(milliseconds: 160);
  static const number = Duration(milliseconds: 150);
  static const field = Duration(milliseconds: 150);

  static const popup = Duration(milliseconds: 200);
  static const sheet = Duration(milliseconds: 250);

  /// 장바구니 숫자가 커지는 시간. 돌아오는 시간도 같다.
  static const badge = Duration(milliseconds: 100);

  /// 빠르게 시작해 부드럽게 멈춘다.
  static const curve = Cubic(0.23, 1, 0.32, 1);

  static const pressScale = 0.97;
  static const badgeScale = 1.15;

  /// 팝업이 커지기 시작하는 크기.
  static const popupScale = 0.95;

  /// 「동작 줄이기」면 이동과 크기 변화를 없앤다. 색은 그대로 바뀐다.
  static bool still(BuildContext context) =>
      MediaQuery.reduceMotionOf(context) ||
      MediaQuery.disableAnimationsOf(context);

  /// 이동 · 크기 변화에 쓸 시간. 「동작 줄이기」면 0 이다.
  static Duration move(BuildContext context, Duration duration) =>
      still(context) ? Duration.zero : duration;
}

/// 누르는 동안 [child] 를 조금 작게 보인다. 누르는 동작 자체는 [child] 가 처리한다.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    this.enabled = true,
    this.scale = AppMotion.pressScale,
    required this.child,
  });

  final bool enabled;
  final double scale;
  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  /// 가장 안쪽이 먼저 받는다. 카드 안의 버튼을 누를 때 카드까지 작아지지 않게 한다.
  static int? _claimed;

  int? _pointer;
  Offset _start = Offset.zero;

  void _down(PointerDownEvent e) {
    if (!widget.enabled || _pointer != null || _claimed == e.pointer) return;
    _claimed = e.pointer;
    _start = e.position;
    setState(() => _pointer = e.pointer);
  }

  void _release(PointerEvent e) {
    if (e.pointer == _pointer) setState(() => _pointer = null);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    // 목록을 밀기 시작하면 누른 것이 아니다.
    onPointerMove: (e) {
      if ((e.position - _start).distance > kTouchSlop) _release(e);
    },
    onPointerUp: _release,
    onPointerCancel: _release,
    child: AnimatedScale(
      scale: _pointer != null && widget.enabled && !AppMotion.still(context)
          ? widget.scale
          : 1,
      duration: AppMotion.move(context, AppMotion.press),
      curve: AppMotion.curve,
      child: widget.child,
    ),
  );
}

/// 물결 없이 살짝 작아지는 누르는 칸. 화면 낭독기에는 버튼이다.
class Tappable extends StatelessWidget {
  const Tappable({
    super.key,
    required this.onTap,
    this.label,
    this.selected,
    this.scale = AppMotion.pressScale,
    required this.child,
  });

  final VoidCallback? onTap;

  /// 여러 개 중 선택된 칸인지. 탭 · 하단 메뉴에서 넣는다.
  final bool? selected;

  /// 화면 낭독기가 읽는 이름. 넣으면 [child] 의 글자는 읽지 않는다.
  final String? label;
  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: onTap != null,
    selected: selected,
    label: label,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: PressScale(
        enabled: onTap != null,
        scale: scale,
        child: ExcludeSemantics(excluding: label != null, child: child),
      ),
    ),
  );
}

/// 흐리게 사라지거나 살짝 커지며 나타나는 표시(체크 · 점 · 눈 아이콘).
class FadeMark extends StatelessWidget {
  const FadeMark({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: visible ? 1 : 0,
    duration: AppMotion.check,
    curve: AppMotion.curve,
    child: AnimatedScale(
      scale: visible || AppMotion.still(context) ? 1 : 0.8,
      duration: AppMotion.move(context, AppMotion.check),
      curve: AppMotion.curve,
      child: child,
    ),
  );
}
