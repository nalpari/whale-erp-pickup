import 'package:flutter/material.dart';

import '../widgets/app_theme.dart';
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
    this.header = HeaderLook.plain,
    this.dirty = false,
    this.busy = false,
    this.busyMessage,
    this.action,
    this.background = AppColors.page,
    this.bottom,
  });

  /// 머리줄 높이. 상태 표시줄은 따로 더한다.
  static const headerHeight = 60.0;

  final AppScreen screen;
  final Widget child;

  /// 데이터로 정해지는 화면 이름(메뉴 이름 등). 비면 화면 목록의 이름이다.
  final String? title;
  final HeaderLook header;
  final bool dirty;
  final bool busy;
  final String? busyMessage;
  final Widget? action;
  final Color background;

  /// 화면 아래에 붙는 버튼 등. 홈 표시줄을 피하고, 하위 화면이면 키보드 위로 올라간다.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final overPhoto = header != HeaderLook.plain;
    final clear = header == HeaderLook.overPhoto;
    final sub = screen.kind == ScreenKind.sub;
    final popup = screen.kind == ScreenKind.popup;
    final iconColor = clear ? Colors.white : AppColors.ink;
    return BackScope(
      screen: screen,
      dirty: dirty,
      busy: busy,
      busyMessage: busyMessage,
      child: Scaffold(
        backgroundColor: background,
        extendBodyBehindAppBar: overPhoto,
        appBar: AppBar(
          toolbarHeight: headerHeight,
          automaticallyImplyLeading: false,
          backgroundColor: clear ? Colors.transparent : Colors.white,
          // 사진이 밝거나 없어도(기본 그림) 흰 상태 표시줄 · 아이콘이 읽히게 위쪽을 어둡게 한다.
          // flexibleSpace 는 느슨한 제약을 받아 채우게 한다.
          flexibleSpace: clear
              ? const SizedBox.expand(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x66000000), Color(0x00000000)],
                      ),
                    ),
                  ),
                )
              : null,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          shape: clear
              ? null
              : const Border(bottom: BorderSide(color: AppColors.page)),
          titleSpacing: sub ? 8 : 22,
          title: Row(
            children: [
              if (sub)
                IconButton(
                  onPressed: appNav.back,
                  tooltip: '뒤로',
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  padding: EdgeInsets.zero,
                  style: clear
                      ? IconButton.styleFrom(backgroundColor: AppColors.shade)
                      : null,
                  icon: Icon(
                    Icons.arrow_back_ios_new,
                    size: 24,
                    color: iconColor,
                  ),
                ),
              if (sub) const SizedBox(width: 14),
              Expanded(
                child: clear
                    ? const SizedBox()
                    : Text(
                        title ?? screen.title,
                        style: AppText.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ],
          ),
          actions: [
            // 풀팝업은 오른쪽 위 X 로 닫는다(NAV-01). ← 와 함께 두지 않는다(NAV-02).
            if (popup)
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: IconButton(
                  onPressed: appNav.back,
                  tooltip: '닫기',
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  icon: const Icon(Icons.close, size: 24, color: AppColors.ink),
                ),
              ),
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  child: IconTheme.merge(
                    data: IconThemeData(color: iconColor),
                    child: AbsorbPointer(
                      absorbing: busy,
                      // 사진 위에서는 ← 처럼 어두운 원을 깔아 밝은 사진에서도 보이게 한다.
                      child: clear
                          ? DecoratedBox(
                              decoration: const BoxDecoration(
                                color: AppColors.shade,
                                shape: BoxShape.circle,
                              ),
                              child: action,
                            )
                          : action,
                    ),
                  ),
                ),
              ),
          ],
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
                  child: SafeArea(top: false, child: bottom!),
                ),
              ),
      ),
    );
  }
}
