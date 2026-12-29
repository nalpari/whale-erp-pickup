import 'dart:math' show min;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'app_theme.dart';

/// 스크롤하는 동안 화면 아래에 떠 있다가 내용 안의 제자리([DockSlot])에 닿으면 멈추는 버튼.
/// 멈춘 뒤로는 내용과 함께 움직인다. 버튼은 하나이고 그리는 자리만 옮기므로 내용 높이가 변하지 않는다.
class DockScroll extends StatefulWidget {
  const DockScroll({
    super.key,
    required this.slot,
    required this.button,
    this.side = AppSpace.edge,
    required this.child,
  });

  /// [child] 안에 놓은 [DockSlot] 의 키.
  final GlobalKey slot;
  final Widget button;

  /// 버튼의 좌우 여백. 제자리의 여백과 같아야 한다.
  final double side;
  final Widget child;

  @override
  State<DockScroll> createState() => _DockScrollState();
}

class _DockScrollState extends State<DockScroll> {
  final _scroll = ScrollController();
  final _laidOut = _Ping();
  late final _moved = Listenable.merge([_scroll, _laidOut]);
  Drag? _drag;

  @override
  void dispose() {
    _drag?.cancel();
    _scroll.dispose();
    _laidOut.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: _OnLayout(onLayout: _laidOut.call, child: widget.child),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _Dock(
              slot: widget.slot,
              moved: _moved,
              // 버튼에서 시작한 끌기도 내용을 스크롤한다.
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onVerticalDragStart: (d) =>
                    _drag = _scroll.position.drag(d, () => _drag = null),
                onVerticalDragUpdate: (d) => _drag?.update(d),
                onVerticalDragEnd: (d) => _drag?.end(d),
                onVerticalDragCancel: () => _drag?.cancel(),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    widget.side,
                    _RenderDock.above,
                    widget.side,
                    safe > 12 ? safe : 12,
                  ),
                  child: widget.button,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 버튼이 멈출 제자리. 같은 버튼을 보이지 않게 놓아 높이를 맞춘다.
class DockSlot extends StatelessWidget {
  const DockSlot({required GlobalKey super.key, required this.button});

  final Widget button;

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    child: Visibility(
      visible: false,
      maintainState: true,
      maintainAnimation: true,
      maintainSize: true,
      child: button,
    ),
  );
}

class _Ping extends ChangeNotifier {
  void call() => notifyListeners();
}

/// 내용의 높이나 자리가 바뀌면 같은 프레임에 알린다.
class _OnLayout extends SingleChildRenderObjectWidget {
  const _OnLayout({required this.onLayout, required super.child});

  final VoidCallback onLayout;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOnLayout(onLayout);

  @override
  void updateRenderObject(BuildContext context, _RenderOnLayout box) =>
      box.onLayout = onLayout;
}

class _RenderOnLayout extends RenderProxyBox {
  _RenderOnLayout(this.onLayout);

  VoidCallback onLayout;

  @override
  void performLayout() {
    super.performLayout();
    onLayout();
  }
}

class _Dock extends SingleChildRenderObjectWidget {
  const _Dock({required this.slot, required this.moved, required super.child});

  final GlobalKey slot;
  final Listenable moved;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderDock(slot, moved);

  @override
  void updateRenderObject(BuildContext context, _RenderDock box) =>
      box.slot = slot;
}

/// 떠 있는 자리에 놓이고, 제자리가 그보다 위로 올라오면 제자리에 그린다.
/// 자리는 그릴 때 계산해서 내용과 한 프레임도 어긋나지 않는다.
class _RenderDock extends RenderProxyBox {
  _RenderDock(this._slot, this._moved);

  /// 떠 있을 때 버튼 위의 흰 자리. 맨 위 1 은 구분선이다.
  static const above = 12.0;

  final Listenable _moved;

  GlobalKey _slot;
  set slot(GlobalKey value) {
    if (value == _slot) return;
    _slot = value;
    _onMoved();
  }

  void _onMoved() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _moved.addListener(_onMoved);
  }

  @override
  void detach() {
    _moved.removeListener(_onMoved);
    super.detach();
  }

  /// 떠 있는 자리에서 제자리까지의 거리. 0 보다 크면 제자리가 아직 아래에 있다.
  double get _gap {
    final box = _slot.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return 0;
    return globalToLocal(box.localToGlobal(Offset.zero)).dy - above;
  }

  Offset get _shift => Offset(0, min(0, _gap));

  @override
  void paint(PaintingContext context, Offset offset) {
    final gap = _gap;
    if (gap > 0) {
      context.canvas
        ..drawRect(offset & size, Paint()..color = Colors.white)
        ..drawRect(
          offset & Size(size.width, 1),
          Paint()..color = AppColors.tabLine,
        );
    }
    super.paint(context, offset + Offset(0, min(0, gap)));
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: _shift,
        position: position,
        hitTest: (result, at) => child?.hitTest(result, position: at) ?? false,
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final shift = _shift;
    transform.translateByDouble(shift.dx, shift.dy, 0, 1);
  }
}
