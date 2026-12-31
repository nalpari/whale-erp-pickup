import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/app_theme.dart';
import '../widgets/top_nav.dart';
import 'app_nav.dart';
import 'screens.dart';

/// 머리줄 모양. 사진이 맨 위에 오는 화면(점포 메인)은 사진 위에 겹친다.
enum HeaderLook {
  plain,

  /// 사진 위에 투명하게 겹친다. 화면 이름은 보이지 않는다.
  overPhoto,

  /// 사진을 지나 내려왔을 때 — 겹친 채로 흰 바탕과 화면 이름을 보인다(SMN-08).
  overPhotoFilled,
}

/// 모든 화면의 틀. 공통 머리줄(NAV-01 · NAV-02)과 뒤로가기를 함께 넣는다.
class ScreenFrame extends StatelessWidget {
  const ScreenFrame({
    super.key,
    required this.screen,
    required this.child,
    this.title,
    this.logo,
    this.header = HeaderLook.plain,
    this.dirty = false,
    this.busy = false,
    this.busyMessage,
    this.holdBack = false,
    this.onBack,
    this.action,
    this.background = AppColors.page,
    this.bottom,
  });

  /// 머리줄 높이(`TopNav`). 상태 표시줄은 따로 더한다.
  static const headerHeight = 54.0;

  /// 글자를 키우면 제목 줄만큼 머리줄도 커진다.
  static double headerHeightOf(BuildContext context) {
    final title = AppText.headline;
    final line = MediaQuery.textScalerOf(context).scale(title.fontSize!);
    return max(headerHeight, line * title.height!);
  }

  final AppScreen screen;
  final Widget child;

  /// 데이터로 정해지는 화면 이름(메뉴 이름 등). 비면 화면 목록의 이름이다.
  final String? title;

  /// 있으면 제목 대신 가운데에 보인다(홈의 가로 로고). 낭독기는 로고 대신 화면 이름을 읽는다.
  final Widget? logo;
  final HeaderLook header;
  final bool dirty;
  final bool busy;
  final String? busyMessage;

  /// 누르기는 받고 뒤로가기만 막는다(PG 결제창 · 결제 확인 중, NAV-08). 누르면 [busyMessage] 토스트다.
  final bool holdBack;

  /// 바로 전 화면이 아닌 곳으로 가는 뒤로가기(NAV-08 결제 실패 → 장바구니). 흐름 끝 화면에서 쓴다.
  final VoidCallback? onBack;
  final Widget? action;
  final Color background;

  /// 화면 아래에 붙는 버튼 등. 하위 화면이면 키보드 위로 올라간다.
  /// 홈 표시줄은 넣은 위젯이 스스로 피한다(`BottomNav` · `BottomBar`). 가이드의 아래 여백이
  /// 「12, 안전 영역이 더 크면 그만큼」이라 바깥에서 안전 영역을 더하면 두 번 띄워진다.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final overPhoto = header != HeaderLook.plain;
    final clear = header == HeaderLook.overPhoto;
    final sub = screen.kind == ScreenKind.sub;
    final popup = screen.kind == ScreenKind.popup;
    return BackScope(
      screen: screen,
      dirty: dirty,
      busy: busy || holdBack,
      busyMessage: busyMessage,
      onBack: onBack,
      child: Scaffold(
        backgroundColor: background,
        extendBodyBehindAppBar: overPhoto,
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(headerHeightOf(context)),
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            // light · dark 에는 바탕색이 없어 Android 14 이하에서 엔진 기본값(회색)이 깔린다.
            value:
                (clear ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                    .copyWith(statusBarColor: Colors.transparent),
            child: Container(
              // 선은 흰 머리줄(`TopNav`) 위에 그려야 보인다.
              foregroundDecoration: clear
                  ? null
                  : const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.page)),
                    ),
              decoration: BoxDecoration(
                color: clear ? null : Colors.white,
                // 사진이 밝거나 없어도(기본 그림) 흰 상태 표시줄이 읽히게 위쪽을 어둡게 한다.
                gradient: clear
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x66000000), Color(0x00000000)],
                      )
                    : null,
              ),
              child: SafeArea(
                bottom: false,
                child: TopNav(
                  title: title ?? screen.title,
                  logo: logo,
                  onPhoto: clear,
                  // AppBar 처럼 Android 에서만 제목을 화면 이름으로 읽게 한다. 사진 위는 제목이 없다.
                  namesRoute: !clear && _namesRoute(Theme.of(context).platform),
                  onBack: sub ? appNav.back : null,
                  // 풀팝업은 오른쪽 위 X 로 닫는다(NAV-01). ← 와 함께 두지 않는다(NAV-02).
                  onClose: popup ? appNav.back : null,
                  action: action == null
                      ? null
                      : AbsorbPointer(absorbing: busy, child: action),
                ),
              ),
            ),
          ),
        ),
        body: AbsorbPointer(
          absorbing: busy,
          child: SafeArea(
            top: !overPhoto,
            bottom: bottom == null,
            child: child,
          ),
        ),
        bottomNavigationBar: bottom == null
            ? null
            : AbsorbPointer(
                absorbing: busy,
                child: Padding(
                  // 아래 탭은 키보드에 가려지고, 하위 화면의 버튼은 키보드 위로 올라간다.
                  padding: EdgeInsets.only(
                    bottom: screen.kind == ScreenKind.tabRoot
                        ? 0
                        : MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  child: bottom,
                ),
              ),
      ),
    );
  }
}

/// AppBar 와 같은 조건: iOS · macOS 는 화면 이름을 따로 붙이지 않는다.
bool _namesRoute(TargetPlatform p) =>
    p != TargetPlatform.iOS && p != TargetPlatform.macOS;
