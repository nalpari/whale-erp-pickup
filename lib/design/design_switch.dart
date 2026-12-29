import 'dart:math' show max;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';

import '../navigation/app_nav.dart';
import '../widgets/app_theme.dart';
import '../widgets/motion.dart';
import 'design_app.dart';

/// 고객 앱과 디자인 가이드를 오가는 개발용 버튼. lib/main.dart 가 개발용 실행에서만 쓴다.
/// 이 파일과 lib/main.dart 의 몇 줄을 지우면 원래대로 돌아간다.
///
/// 가이드가 열린 동안 고객 앱은 화면 뒤에 그대로 살아 있다. 두 앱은 같은 이름([appNav])으로 화면을
/// 옮기므로, 가이드를 열 때마다 새 [AppNav] 로 바꾸고 돌아올 때 고객 앱의 것으로 되돌린다.
class DesignSwitch extends StatefulWidget {
  const DesignSwitch({super.key, required this.app});

  final Widget app;

  @override
  State<DesignSwitch> createState() => _DesignSwitchState();
}

class _DesignSwitchState extends State<DesignSwitch>
    with WidgetsBindingObserver {
  final _resting = GlobalKey();

  /// 가이드를 여는 동안 맡아 두는 고객 앱의 이동 기록. null 이면 고객 앱이 보인다.
  AppNav? _appNav;
  late MediaQueryData _media;
  final _paused = <State>[];

  /// 팝업이나 바텀시트가 열려 있는지. 그 안의 버튼을 가리지 않게 숨긴다.
  bool _covered = false;

  /// 끌어서 옮긴 자리(왼쪽 위). 옮기지 않았으면 null 이고, 앱을 새로 실행하면 처음 자리로 돌아간다.
  Offset? _at;

  /// 끌기 시작할 때 손가락과 버튼 왼쪽 위의 거리. 끄는 동안에만 있다.
  Offset? _grab;

  bool get _open => _appNav != null;

  @override
  void initState() {
    super.initState();
    // 고객 앱보다 먼저 등록해야 기기 뒤로가기를 먼저 받는다.
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_onFocus);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocus);
    WidgetsBinding.instance.removeObserver(this);
    if (_appNav case final nav?) appNav = nav;
    super.dispose();
  }

  /// 가이드가 보이면 기기 뒤로가기를 가이드에만 보낸다.
  @override
  Future<bool> didPopRoute() async {
    if (!_open) return false;
    await appNav.back();
    return true;
  }

  /// 버튼의 자리. 화면이 작아져도 상태 표시줄과 홈 막대 안쪽에 있다.
  Offset _place(MediaQueryData media) {
    final area = media.viewPadding.deflateRect(Offset.zero & media.size);
    // 처음 자리는 하단 메뉴 · 화면 아래 고정 버튼 · 토스트보다 위다.
    final at =
        _at ??
        Offset(
          area.right - _Button.size - 12,
          area.bottom - 152 - _Button.size,
        );
    return Offset(
      at.dx.clamp(area.left, max(area.left, area.right - _Button.size)),
      at.dy.clamp(area.top, max(area.top, area.bottom - _Button.size)),
    );
  }

  /// 팝업과 바텀시트는 열리면 포커스를 가져가고 닫히면 돌려준다.
  void _onFocus() {
    final context = FocusManager.instance.primaryFocus?.context;
    final covered =
        context != null &&
        context.mounted &&
        ModalRoute.of(context) is PopupRoute;
    if (mounted && covered != _covered) setState(() => _covered = covered);
  }

  void _toggle() {
    final app = _resting.currentContext! as _RestingElement;
    if (_appNav case final nav?) {
      appNav = nav;
      for (final state in _paused.where((s) => s.mounted)) {
        WidgetsBinding.instance.addObserver(state as WidgetsBindingObserver);
      }
      _paused.clear();
      app.wake();
      setState(() => _appNav = null);
    } else {
      _media = MediaQuery.of(context);
      _pause(app);
      final nav = appNav;
      appNav = AppNav();
      setState(() => _appNav = nav);
    }
  }

  /// Android 의 밀어서 뒤로가기와 iOS 의 상태 표시줄 누르기는 가려진 화면에도 간다. 그동안 끊는다.
  /// 딥링크는 고객 앱이 계속 받고, 입력칸은 포커스를 잃을 때 스스로 끊는다.
  void _pause(Element element) {
    if (element is StatefulElement &&
        element.widget is! WidgetsApp &&
        element.widget is! EditableText) {
      final state = element.state;
      if (state is WidgetsBindingObserver &&
          WidgetsBinding.instance.removeObserver(
            state as WidgetsBindingObserver,
          )) {
        _paused.add(state);
      }
    }
    element.visitChildren(_pause);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final place = _place(media);
    // 키보드 · 팝업 · 바텀시트가 열리면 가리지 않게 숨긴다. 끄는 도중이면 그 자리에서 끝난다.
    final shown = media.viewInsets.bottom == 0 && !_covered;
    if (!shown) _grab = null;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: _open,
            child: TickerMode(
              enabled: !_open,
              child: ExcludeFocus(
                excluding: _open,
                // 가이드의 키보드 등으로 가려진 화면이 다시 그려지지 않게 한다.
                child: MediaQuery(
                  data: _open ? _media : media,
                  child: _Resting(
                    key: _resting,
                    resting: _open,
                    child: widget.app,
                  ),
                ),
              ),
            ),
          ),
          if (_open) const DesignApp(),
          if (shown)
            Positioned(
              left: place.dx,
              top: place.dy,
              // 조금이라도 끌면 누르기는 취소된다.
              child: GestureDetector(
                excludeFromSemantics: true,
                dragStartBehavior: DragStartBehavior.down,
                onPanStart: (d) =>
                    setState(() => _grab = d.globalPosition - place),
                onPanUpdate: (d) => setState(() {
                  _at = d.globalPosition - _grab!;
                  _at = _place(media);
                }),
                onPanEnd: (_) => setState(() => _grab = null),
                onPanCancel: () => setState(() => _grab = null),
                child: AnimatedScale(
                  scale: _grab != null && !AppMotion.still(context) ? 1.08 : 1,
                  duration: AppMotion.press,
                  curve: AppMotion.curve,
                  child: _Button(guide: _open, onTap: _toggle),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 가려진 동안 핫 리로드를 미룬다. 그때 다시 그리면 가이드의 [appNav] 를 읽어 두 앱이 섞인다.
class _Resting extends StatelessWidget {
  const _Resting({super.key, required this.resting, required this.child});

  final bool resting;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;

  @override
  StatelessElement createElement() => _RestingElement(this);
}

class _RestingElement extends StatelessElement {
  _RestingElement(super.widget);

  var _missed = false;

  @override
  // ignore: must_call_super
  void reassemble() {
    if ((widget as _Resting).resting) {
      _missed = true;
    } else {
      super.reassemble();
    }
  }

  /// 고객 앱의 [appNav] 로 모두 다시 그린다. 상태는 그대로다. 미룬 핫 리로드는 이때 적용한다.
  void wake() {
    if (_missed) {
      _missed = false;
      super.reassemble();
    } else {
      _redraw(this);
    }
  }

  static void _redraw(Element element) {
    element
      ..markNeedsBuild()
      ..visitChildren(_redraw);
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.guide, required this.onTap});

  static const size = 48.0;

  final bool guide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    label: guide ? '고객 앱으로 돌아가기' : '디자인 가이드 열기',
    onTap: onTap,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.ink,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Text(
        guide ? '앱' : '디자인',
        textScaler: TextScaler.noScaling,
        style: const TextStyle(
          fontFamily: AppText.family,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    ),
  );
}
