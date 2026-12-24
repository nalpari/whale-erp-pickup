import 'package:flutter/material.dart';

import '../widgets/app_theme.dart';
import 'app_nav.dart';
import 'screens.dart';

/// 모든 화면의 틀. 공통 머리줄(NAV-01 · NAV-02)과 뒤로가기를 함께 넣는다.
class ScreenFrame extends StatelessWidget {
  const ScreenFrame({
    super.key,
    required this.screen,
    required this.child,
    this.dirty = false,
    this.busy = false,
    this.busyMessage,
    this.action,
    this.background = AppColors.page,
    this.bottom,
  });

  final AppScreen screen;
  final Widget child;
  final bool dirty;
  final bool busy;
  final String? busyMessage;
  final Widget? action;
  final Color background;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return BackScope(
      screen: screen,
      dirty: dirty,
      busy: busy,
      busyMessage: busyMessage,
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          toolbarHeight: 60,
          automaticallyImplyLeading: false,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: const Border(bottom: BorderSide(color: AppColors.page)),
          titleSpacing: screen.kind == ScreenKind.sub ? 8 : 22,
          title: Row(
            children: [
              if (screen.kind == ScreenKind.sub)
                IconButton(
                  onPressed: appNav.back,
                  tooltip: '뒤로',
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    size: 24,
                    color: AppColors.ink,
                  ),
                ),
              if (screen.kind == ScreenKind.sub) const SizedBox(width: 14),
              Expanded(child: Text(screen.title, style: AppText.title)),
            ],
          ),
          actions: [
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(right: 22),
                child: Center(
                  child: AbsorbPointer(absorbing: busy, child: action),
                ),
              ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: busy,
          child: SafeArea(child: child),
        ),
        bottomNavigationBar: bottom == null
            ? null
            : AbsorbPointer(absorbing: busy, child: bottom),
      ),
    );
  }
}
