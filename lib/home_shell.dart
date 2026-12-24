import 'package:flutter/material.dart';

import 'member/member_scope.dart';
import 'member/screens/my_page.dart';
import 'navigation/app_nav.dart';
import 'navigation/screen_frame.dart';
import 'navigation/screens.dart';
import 'widgets/app_theme.dart';

/// 탭 첫 화면 넷과 아래 탭. 홈 · 찜 · 주문내역 내용은 담당 일감에서 채운다.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _icons = {
    AppScreen.home: Icons.home_outlined,
    AppScreen.favorites: Icons.star_border,
    AppScreen.orders: Icons.receipt_long_outlined,
    AppScreen.myPage: Icons.person_outline,
  };

  /// 홈 말고는 회원만 연다. 비회원이면 로그인한 뒤 누른 탭으로 간다(NAV-07).
  Future<void> _select(BuildContext context, AppScreen tab) async {
    // 연달아 누르면 로그인 화면이 두 번 열린다.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    if (tab != AppScreen.home && MemberScope.read(context).value == null) {
      if (await appNav.push<bool>(AppScreen.login) != true) return;
    }
    appNav.tab.value = tab;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: appNav.tab,
    builder: (context, tab, _) => ScreenFrame(
      screen: tab,
      background: Colors.white,
      bottom: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.page,
        selectedIndex: AppScreen.tabs.indexOf(tab),
        onDestinationSelected: (i) => _select(context, AppScreen.tabs[i]),
        destinations: [
          for (final t in AppScreen.tabs)
            NavigationDestination(icon: Icon(_icons[t]), label: t.title),
        ],
      ),
      child: IndexedStack(
        index: AppScreen.tabs.indexOf(tab),
        children: [
          for (final t in AppScreen.tabs)
            t == AppScreen.myPage
                ? const MyPage()
                : Center(
                    child: Text('${t.title} 화면 준비 중', style: AppText.body),
                  ),
        ],
      ),
    ),
  );
}
