import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../widgets/app_theme.dart';
import '../widgets/layer_popup.dart';
import '../widgets/motion.dart';
import '../widgets/photo.dart';
import 'screens.dart';

/// 화면 이동 · 뒤로가기를 한 곳에서 처리한다(PL-NAVBCK NAV-18).
/// 화면 코드는 Navigator · PopScope 를 직접 쓰지 않고 이 객체와 [BackScope] 만 쓴다.
/// 값은 개발용 디자인 가이드(lib/design/design_switch.dart)만 바꾼다. 그 파일을 지우면 final 로 되돌린다.
AppNav appNav = AppNav();

/// 지금의 [appNav] 로 움직이는 앱의 틀. [first] 에서 시작한다.
Widget navApp({
  required String title,
  required ThemeData theme,
  required AppScreen first,
}) => MaterialApp(
  title: title,
  debugShowCheckedModeBanner: false,
  theme: theme,
  navigatorKey: appNav.navigatorKey,
  navigatorObservers: [appNav.gate],
  builder: appNav.gated,
  onGenerateRoute: (_) => null,
  onGenerateInitialRoutes: (_) => appNav.initialRoutes(first),
);

class AppNav {
  final navigatorKey = GlobalKey<NavigatorState>();

  /// 화면 · 바텀시트 · 팝업이 열리거나 닫히는 동안 앱 전체가 누른 것을 받지 않는다.
  /// 빠르게 두 번 누르면 두 번째가 같은 자리에 새로 뜬 것(점포 정보의 줄, 시트 뒤 어둠,
  /// 다시 보인 화면의 ← 등)에 닿기 때문이다. 「동작 줄이기」면 움직임이 없어 [settle] 동안 받지 않고, 움직임이 길어도 [settle] 까지만 막는다.
  static const settle = Duration(milliseconds: 300);

  final moving = ValueNotifier(false);
  late final gate = _Gate(_hold);

  /// MaterialApp 의 builder 로 넣는다.
  Widget gated(BuildContext context, Widget? child) => ValueListenableBuilder(
    valueListenable: moving,
    builder: (_, m, c) => IgnorePointer(ignoring: m, child: c),
    child: child,
  );

  /// 지금 기다리는 이동. 새 이동이 오면 앞의 것은 그만 센다.
  int _move = 0;

  /// 움직임 길이만큼(최대 [settle]) 프레임으로 센다. 타이머가 아니라서 시험의 pumpAndSettle 도 끝날 때까지 기다린다.
  void _hold(Route<dynamic> route, {required bool back}) {
    final d = route is TransitionRoute
        ? (back ? route.reverseTransitionDuration : route.transitionDuration)
        : Duration.zero;
    // 페이지 이동(500ms)은 끝부분이 거의 멈춰 있고, 밀어서 닫으면 그보다 짧다. [settle] 을 넘겨 막지 않는다.
    final wait = d == Duration.zero || d > settle ? settle : d;
    final move = ++_move;
    Duration? start;
    void tick(Duration now) {
      if (move != _move) return;
      start ??= now;
      if (now - start! >= wait) {
        _moved(false);
      } else {
        SchedulerBinding.instance.scheduleFrameCallback(tick);
      }
    }

    _moved(true);
    SchedulerBinding.instance.scheduleFrameCallback(tick);
  }

  /// 화면을 그리는 중(build 안에서 이동)이면 다음 프레임에 바꾼다.
  void _moved(bool on) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => moving.value = on);
    } else {
      moving.value = on;
    }
  }

  // 다른 탭이나 화면에 다녀오면 종료 안내부터 다시 시작한다(NAV-14).
  late final tab = ValueNotifier<AppScreen>(AppScreen.home)
    ..addListener(_cancelExit);

  /// 화면 만들기. 앱 시작 때 한 번 등록한다. 탭 첫 화면 넷은 [AppScreen.home] 하나로 만든다.
  late Widget Function(AppScreen screen, Object? args) builder;

  /// 홈 종료 안내가 보이는 동안 켜져 있다(NAV-14).
  Timer? _exitAsked;

  void _cancelExit() {
    _exitAsked?.cancel();
    _exitAsked = null;
  }

  OverlayEntry? _toast;
  var _moving = GlobalKey<_MovingToastState>();

  /// 맨 아래에 탭 화면이 있는지. 로그인 화면이나 푸시로 시작하면 없다.
  bool _hasShell = false;

  /// 화면이 떠 있는지. 앱을 시작하는 중이면 아니다.
  bool get isReady => navigatorKey.currentState != null;

  NavigatorState get _navigator => navigatorKey.currentState!;

  Route<T> route<T>(AppScreen screen, {Object? args}) {
    // 바로 연 화면의 ← 가 fallback 을 같은 값으로 연다(점포 번호 등).
    final settings = RouteSettings(name: screen.name, arguments: args);
    final context = navigatorKey.currentContext;
    // 움직임 줄이기 설정이면 움직이지 않는다(NAV-17).
    // iOS 의 「동작 줄이기」는 disableAnimations 가 아니라 reduceMotion 으로만 온다.
    if (context != null &&
        (MediaQuery.disableAnimationsOf(context) ||
            PlatformDispatcher.instance.accessibilityFeatures.reduceMotion)) {
      return _StillRoute<T>(
        settings: settings,
        builder: (_) => builder(screen, args),
      );
    }
    return MaterialPageRoute<T>(
      settings: settings,
      // 풀팝업은 아래에서 올라온다(NAV-17).
      fullscreenDialog: screen.kind == ScreenKind.popup,
      builder: (_) => builder(screen, args),
    );
  }

  /// 첫 화면. 앱을 새로 열 때마다 상태를 처음으로 되돌린다.
  List<Route<dynamic>> initialRoutes(AppScreen screen) {
    _cancelExit();
    // 앞 앱(시험)에서 움직이던 중이었으면 푼다.
    _move++;
    if (moving.value) _moved(false);
    tab.value = AppScreen.home;
    _hasShell = screen.kind == ScreenKind.tabRoot;
    return [route<void>(screen)];
  }

  Future<T?> push<T>(AppScreen screen, {Object? args}) {
    _cancelExit();
    return _navigator.push(route<T>(screen, args: args));
  }

  void replace(AppScreen screen, {Object? args}) {
    if (!_navigator.canPop()) _hasShell = screen.kind == ScreenKind.tabRoot;
    _navigator.pushReplacement(route<void>(screen, args: args));
  }

  /// 위에 쌓인 화면을 모두 닫고 탭 첫 화면을 연다.
  void goTab(AppScreen target) {
    assert(target.kind == ScreenKind.tabRoot);
    tab.value = target;
    if (_hasShell) {
      _navigator.popUntil((r) => r.isFirst);
    } else {
      // 위 화면을 먼저 닫으면 맨 아래의 로그인 화면이 잠깐 보이므로 한 번에 바꾼다.
      reset(target);
    }
  }

  /// 이동 기록을 모두 지우고 [screen] 을 연다(NAV-18 비우기 — 주문완료 · 로그아웃 · 회원 탈퇴 · 푸시로 바로 열기).
  void reset(AppScreen screen, {Object? args}) {
    final isTab = screen.kind == ScreenKind.tabRoot;
    if (isTab) tab.value = screen;
    _hasShell = isTab;
    _navigator.pushAndRemoveUntil(
      route<void>(isTab ? AppScreen.home : screen, args: args),
      (_) => false,
    );
  }

  /// 머리줄 ← 와 기기 뒤로가기가 함께 쓰는 뒤로가기. 위에 뜬 것부터 닫는다(NAV-12).
  Future<void> back() => _navigator.maybePop();

  /// 화면 · 바텀시트 · 팝업이 열리거나 닫히는 움직임이 끝날 때까지 기다린다. 그동안 부른 [back] 은 무시될 수 있다.
  Future<void> untilSettled() {
    if (!moving.value) return Future.value();
    final done = Completer<void>();
    void check() {
      if (moving.value) return;
      moving.removeListener(check);
      done.complete();
    }

    moving.addListener(check);
    return done.future;
  }

  /// 열린 화면 · 바텀시트 · 확인창을 결과와 함께 닫는다. 돌아갈 화면이 없으면 홈으로 간다.
  void close([Object? result]) {
    if (_navigator.canPop()) {
      _navigator.pop(result);
    } else {
      goTab(AppScreen.home);
    }
  }

  /// 2초 안내. 아래에서 올라왔다가 아래로 사라진다.
  /// 화면 맨 위 층에 띄워 바텀시트 · 확인창에 가려지지 않는다.
  /// 보이는 동안 또 부르면 다시 올라오지 않고 글만 바뀐다.
  void toast(String message) {
    if (_moving.currentState case final shown?) return shown.show(message);
    _toast?.remove();
    _moving = GlobalKey();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _MovingToast(
        message,
        key: _moving,
        onGone: () {
          entry.remove();
          if (_toast == entry) _toast = null;
        },
      ),
    );
    _navigator.overlay!.insert(entry);
    _toast = entry;
  }

  /// 입력한 값이 있을 때 나가도 되는지 묻는 레이어 팝업(NAV-13).
  Future<bool> confirmLeave() =>
      popup(title: '입력한 내용이 저장되지 않습니다. 나가시겠습니까?', cancel: '계속 입력', ok: '나가기');

  /// 확인창. [cancel] 이 없으면 버튼 하나짜리 안내창이다.
  /// 모양은 [popup] 과 같다. 뒤로가기 · 어둠을 누르면 false 다.
  Future<bool> confirm(
    String message, {
    String ok = '확인',
    String? cancel = '취소',
  }) => popup(title: message, ok: ok, cancel: cancel);

  Future<void> alert(String message, {String ok = '확인'}) =>
      confirm(message, ok: ok, cancel: null);

  /// 어둠 위에 뜨는 레이어 팝업. [확인] 이면 true, [취소] · 뒤로가기 · 어둠을 누르면 false 다.
  /// [cancel] 이 없으면 버튼 하나다.
  Future<bool> popup({
    required String title,
    InlineSpan? body,
    String ok = '확인',
    String? cancel = '취소',
  }) async {
    final result = await showGeneralDialog<bool>(
      context: navigatorKey.currentContext!,
      barrierDismissible: true,
      barrierLabel: '닫기',
      barrierColor: AppColors.dim,
      transitionDuration: AppMotion.popup,
      pageBuilder: (_, _, _) => SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(22),
            // 열리면 낭독기가 팝업 안에 머문다. 제목은 안의 제목 줄이 한 번 읽는다.
            child: Semantics(
              scopesRoute: true,
              explicitChildNodes: true,
              child: LayerPopup(
                namesRoute: true,
                title: title,
                body: body,
                ok: ok,
                onOk: () => close(true),
                cancel: cancel,
                onCancel: () => close(false),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (context, animation, _, child) {
        final t = animation.drive(CurveTween(curve: AppMotion.curve));
        final start = AppMotion.still(context) ? 1.0 : AppMotion.popupScale;
        return FadeTransition(
          opacity: t,
          child: ScaleTransition(
            scale: t.drive(Tween(begin: start, end: 1.0)),
            child: child,
          ),
        );
      },
    );
    return result ?? false;
  }

  /// 입력이 없는 바텀시트는 [drag] 로 끌어서 닫게 한다.
  Future<T?> sheet<T>(Widget child, {bool drag = false}) =>
      showModalBottomSheet<T>(
        context: navigatorKey.currentContext!,
        isScrollControlled: true,
        useSafeArea: true,
        // 끌어서 닫으면 입력 중 확인(NAV-13)을 거치지 않으므로 끈다.
        enableDrag: drag,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => child,
      );

  /// 시안 모양의 바텀시트(`LayerSheet`). 어둠 · 아래로 끌기 · 뒤로가기로 닫히면 null 이다.
  /// 입력이 있는 시트는 [drag] 를 끈다. 끌어서 닫으면 입력 중 확인(NAV-13)을 거치지 않는다.
  Future<T?> layerSheet<T>(Widget child, {bool drag = true}) {
    final context = navigatorKey.currentContext!;
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: drag,
      backgroundColor: Colors.transparent,
      elevation: 0,
      barrierColor: AppColors.dim,
      barrierLabel: '닫기',
      sheetAnimationStyle: AnimationStyle(
        duration: AppMotion.move(context, AppMotion.sheet),
        reverseDuration: AppMotion.move(context, AppMotion.sheet),
        curve: AppMotion.curve,
        reverseCurve: AppMotion.curve.flipped,
      ),
      builder: (_) => child,
    );
  }

  /// 사진을 화면 가득 보인다. 손가락으로 키우고 X · 뒤로가기로 닫는다.
  Future<void> photo(String? url) => showGeneralDialog<void>(
    context: navigatorKey.currentContext!,
    barrierColor: Colors.black,
    pageBuilder: (_, _, _) => _PhotoView(url),
  );

  Future<void> _onBlocked(
    AppScreen? screen, {
    required bool dirty,
    Future<bool> Function()? askLeave,
    required bool isFirst,
    Object? args,
  }) async {
    if (dirty && !await (askLeave ?? confirmLeave)()) return;
    if (screen?.kind == ScreenKind.tabRoot) {
      _backOnTab();
    } else if (screen?.kind == ScreenKind.flowEnd) {
      goTab(AppScreen.home);
    } else if (isFirst) {
      reset(screen!.fallback!, args: args);
    } else {
      _navigator.pop();
    }
  }

  /// 탭 첫 화면의 기기 뒤로가기(NAV-14).
  void _backOnTab() {
    if (tab.value != AppScreen.home) {
      tab.value = AppScreen.home;
      return;
    }
    if (_exitAsked?.isActive ?? false) {
      SystemNavigator.pop();
      return;
    }
    // 시계가 아니라 타이머로 재야 토스트가 보이는 시간과 같다.
    _exitAsked = Timer(AppMotion.toastShown, () {});
    toast('한 번 더 누르면 앱이 종료됩니다.');
  }
}

/// 화면이나 바텀시트를 감싸 뒤로가기 규칙을 적용한다. 바텀시트는 [screen] 없이 쓴다.
class BackScope extends StatelessWidget {
  const BackScope({
    super.key,
    this.screen,
    this.dirty = false,
    this.busy = false,
    this.busyMessage,
    this.askLeave,
    this.onBack,
    required this.child,
  }) : assert(onBack == null || !dirty);

  final AppScreen? screen;

  /// 입력한 값이 있으면 나가기 전에 확인한다(NAV-13).
  final bool dirty;

  /// 서버 응답을 기다리는 중. 그사이 다른 화면이나 확인창이 위에 열리면
  /// 응답 뒤에 엉뚱한 화면이 닫히므로 누르기와 뒤로가기를 막는다.
  final bool busy;

  /// [busy] 인 동안 뒤로가기를 누르면 보일 토스트(NAV-08 PG 결제 응답 대기).
  final String? busyMessage;

  /// [dirty] 일 때 나가도 되는지 묻는 창. 없으면 [AppNav.confirmLeave] 다.
  final Future<bool> Function()? askLeave;

  /// 바로 전 화면이 아닌 곳으로 가는 뒤로가기(NAV-08 결제 실패 · 주문완료).
  /// [screen] 없이 쓰면 iOS 왼쪽 끝 밀기는 동작하지 않는다(NAV-14).
  final VoidCallback? onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final isFirst = route?.isFirst ?? true;
    final plain =
        screen == null ||
        screen!.kind == ScreenKind.sub ||
        screen!.kind == ScreenKind.popup;
    final canPop = plain && !dirty && !busy && !isFirst && onBack == null;
    // canPop 이 false 면 iOS 는 밀어서 뒤로가기를 아예 시작하지 않아 직접 받는다(NAV-11).
    final edgeSwipe =
        !canPop &&
        screen != null &&
        (screen!.kind == ScreenKind.sub ||
            screen!.kind == ScreenKind.flowEnd) &&
        Theme.of(context).platform == TargetPlatform.iOS;
    // 화면이 움직이는 동안 들어온 시스템 뒤로는 받지 않는다. 닫히는 중인 화면 밑의 화면까지 닫힌다.
    return ValueListenableBuilder(
      valueListenable: appNav.moving,
      builder: (_, moving, child) => PopScope(
        canPop: canPop && !moving,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || appNav.moving.value) return;
          if (busy) {
            if (busyMessage != null) appNav.toast(busyMessage!);
          } else if (onBack case final onBack?) {
            onBack();
          } else {
            appNav._onBlocked(
              screen,
              dirty: dirty,
              askLeave: askLeave,
              isFirst: isFirst,
              args: route?.settings.arguments,
            );
          }
        },
        child: child!,
      ),
      // 화면은 ScreenFrame 이 본문만 막는다 — 머리줄 ← · 가장자리 밀기는 살아 있어야 토스트가 뜬다.
      child: _EdgeSwipe(
        enabled: edgeSwipe,
        child: AbsorbPointer(absorbing: busy && screen == null, child: child),
      ),
    );
  }
}

/// 켜고 끌 때 [child] 의 자리가 바뀌면 입력값이 사라지므로 늘 같은 구조로 감싼다.
class _EdgeSwipe extends StatelessWidget {
  const _EdgeSwipe({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      if (enabled)
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 20,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onHorizontalDragEnd: (d) {
              // 밀다가 되돌리면 나가지 않는다.
              final speed = d.primaryVelocity ?? 0;
              if (speed > 300 || (speed >= 0 && d.localPosition.dx > 80)) {
                appNav.back();
              }
            },
          ),
        ),
    ],
  );
}

/// 화면 이동을 [AppNav._hold] 에 알린다.
class _Gate extends NavigatorObserver {
  _Gate(this.onMove);

  final void Function(Route<dynamic> route, {required bool back}) onMove;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // 앱을 시작할 때 보이는 첫 화면은 기다리지 않는다.
    if (previousRoute != null) onMove(route, back: false);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onMove(route, back: true);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) onMove(newRoute, back: false);
  }
}

/// 움직임 없이 열리는 화면. 밀어서 뒤로가기는 그대로 된다.
class _StillRoute<T> extends MaterialPageRoute<T> {
  _StillRoute({required super.builder, super.settings});

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;
}

/// 아래에서 올라와 2초 보이고 아래로 사라지는 안내. 「동작 줄이기」면 움직이지 않고 흐려지기만 한다.
class _MovingToast extends StatefulWidget {
  const _MovingToast(this.message, {super.key, required this.onGone});

  final String message;

  /// 다 사라진 뒤에 부른다.
  final VoidCallback onGone;

  @override
  State<_MovingToast> createState() => _MovingToastState();
}

class _MovingToastState extends State<_MovingToast>
    with SingleTickerProviderStateMixin {
  late var _message = widget.message;
  late final _shown = AnimationController(
    vsync: this,
    duration: AppMotion.toast,
    reverseDuration: AppMotion.toastOut,
  );
  late final _curve = CurvedAnimation(
    parent: _shown,
    curve: AppMotion.curve,
    reverseCurve: AppMotion.curve.flipped,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _shown.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) widget.onGone();
    });
    _rise();
  }

  /// 사라지는 중이면 그 자리에서 다시 올라온다.
  void show(String message) {
    setState(() => _message = message);
    _rise();
  }

  void _rise() {
    _timer?.cancel();
    _shown.forward();
    _timer = Timer(AppMotion.toastShown - AppMotion.toastOut, () {
      _shown.reverse();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _curve.dispose();
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Toast(_message, animation: _curve);
}

class _Toast extends StatelessWidget {
  const _Toast(this.message, {required this.animation});

  final String message;
  final Animation<double> animation;

  /// 흐린 채로 [AppMotion.toastShift] 아래에서 제자리로 온다.
  Widget _move(BuildContext context, Widget child) {
    final shift = AppMotion.still(context) ? 0.0 : AppMotion.toastShift;
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, shift * (1 - animation.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: 24,
    right: 24,
    bottom:
        MediaQuery.paddingOf(context).bottom +
        MediaQuery.viewInsetsOf(context).bottom +
        96,
    child: IgnorePointer(
      child: _move(
        context,
        Semantics(
          liveRegion: true,
          child: Material(
            color: AppColors.ink.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PhotoView extends StatelessWidget {
  const _PhotoView(this.url);

  final String? url;

  @override
  Widget build(BuildContext context) => BackScope(
    child: Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            maxScale: 4,
            child: AppPhoto(url, fit: BoxFit.contain, dark: true),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 8,
          right: 8,
          child: IconButton(
            onPressed: appNav.back,
            tooltip: '닫기',
            icon: const Icon(Icons.close, color: Colors.white, size: 28),
          ),
        ),
      ],
    ),
  );
}
