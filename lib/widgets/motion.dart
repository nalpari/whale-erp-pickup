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

  /// 안내(토스트)가 올라오는 시간과 내려가는 시간, 그때 움직이는 거리.
  static const toast = Duration(milliseconds: 250);
  static const toastOut = Duration(milliseconds: 200);
  static const toastShift = 24.0;

  /// 안내를 부른 때부터 완전히 사라질 때까지(올라오고 내려가는 시간 포함).
  /// 홈의 종료 판정(NAV-14 2초)도 이 값을 쓴다.
  static const toastShown = Duration(seconds: 2);

  /// 칸이 펼쳐지거나 줄이 접혀 사라지는 시간.
  static const reveal = Duration(milliseconds: 200);

  /// 새로고침 아이콘이 한 바퀴 도는 시간.
  static const spin = Duration(milliseconds: 400);

  /// 숫자나 아이콘이 한 번 커지는 시간. 돌아오는 시간도 같다.
  static const badge = Duration(milliseconds: 100);

  /// 빠르게 시작해 부드럽게 멈춘다.
  static const curve = Cubic(0.23, 1, 0.32, 1);

  /// 목록이 먼 곳까지 스스로 움직이는 시간과 곡선. 천천히 시작해 천천히 멈춘다.
  static const travel = Duration(milliseconds: 400);
  static const travelCurve = Cubic(0.77, 0, 0.175, 1);

  static const pressScale = 0.97;
  static const badgeScale = 1.15;

  /// 하단 메뉴로 화면을 바꿀 때 옆으로 밀리는 거리.
  static const tabShift = 10.0;

  /// 팝업이 커지기 시작하는 크기.
  static const popupScale = 0.95;

  /// 「동작 줄이기」면 이동과 크기 변화를 없앤다. 색은 그대로 바뀐다.
  static bool still(BuildContext context) =>
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .reduceMotion ||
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

/// [value] 가 바뀔 때 한 번 살짝 커졌다 돌아온다. [enabled] 가 거짓이면 커지지 않는다.
class Bump extends StatefulWidget {
  const Bump({
    super.key,
    required this.value,
    this.enabled = true,
    required this.child,
  });

  final Object value;
  final bool enabled;
  final Widget child;

  @override
  State<Bump> createState() => _BumpState();
}

class _BumpState extends State<Bump> with SingleTickerProviderStateMixin {
  late final _bump = AnimationController(
    vsync: this,
    duration: AppMotion.badge,
  );
  late final _scale = Tween(begin: 1.0, end: AppMotion.badgeScale).animate(
    CurvedAnimation(
      parent: _bump,
      curve: AppMotion.curve,
      reverseCurve: AppMotion.curve.flipped,
    ),
  );

  @override
  void didUpdateWidget(Bump old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value ||
        !widget.enabled ||
        AppMotion.still(context)) {
      return;
    }
    // 커지는 중에 또 바뀌면 앞의 then 은 불리지 않고 지금 크기에서 이어진다.
    _bump.forward().then((_) => _bump.reverse());
  }

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}

/// 물결 없이 살짝 작아지는 누르는 칸. 화면 낭독기에는 버튼이다.
class Tappable extends StatelessWidget {
  const Tappable({
    super.key,
    required this.onTap,
    this.label,
    this.selected,
    this.toggled,
    this.scale = AppMotion.pressScale,
    required this.child,
  });

  final VoidCallback? onTap;

  /// 여러 개 중 선택된 칸인지. 탭 · 하단 메뉴에서 넣는다.
  final bool? selected;

  /// 켜고 끄는 버튼이면 켜졌는지. 낭독기가 「켜짐 · 꺼짐」으로 읽는다.
  final bool? toggled;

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
    toggled: toggled,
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

/// [child] 를 펼치며 보이고 접으며 숨긴다. 숨어 있으면 자리를 차지하지 않는다.
/// 「동작 줄이기」면 접고 펼치는 움직임 없이 바로 바뀐다.
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.visible,
    this.onHidden,
    required this.child,
  });

  final bool visible;

  /// 다 접힌 뒤에 부른다.
  final VoidCallback? onHidden;
  final Widget child;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final _open = AnimationController(
    vsync: this,
    duration: AppMotion.reveal,
    value: widget.visible ? 1 : 0,
  )..addStatusListener(_onStatus);
  late final _size = CurvedAnimation(
    parent: _open,
    curve: AppMotion.curve,
    reverseCurve: AppMotion.curve.flipped,
  );

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.dismissed) return;
    // 「동작 줄이기」면 화면을 그리는 중에 끝나므로 다 그린 뒤에 알린다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.visible) widget.onHidden?.call();
    });
  }

  @override
  void didUpdateWidget(Reveal old) {
    super.didUpdateWidget(old);
    if (old.visible == widget.visible) return;
    _open.duration = AppMotion.move(context, AppMotion.reveal);
    widget.visible ? _open.forward() : _open.reverse();
  }

  @override
  void dispose() {
    _size.dispose();
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _open,
    // 접히는 동안 눌러도 반응하지 않는다.
    child: IgnorePointer(
      ignoring: !widget.visible,
      child: ExcludeSemantics(
        excluding: !widget.visible,
        child: FadeTransition(opacity: _open, child: widget.child),
      ),
    ),
    builder: (_, child) => _open.isDismissed
        ? const SizedBox(width: double.infinity)
        : SizeTransition(
            sizeFactor: _size,
            alignment: Alignment.topCenter,
            child: child,
          ),
  );
}
