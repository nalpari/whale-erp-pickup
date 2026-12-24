import 'package:flutter/material.dart';

import 'favorites/favorites_tab.dart';
import 'home/home_tab.dart';
import 'member/member_scope.dart';
import 'member/screens/my_page.dart';
import 'navigation/app_nav.dart';
import 'navigation/screen_frame.dart';
import 'navigation/screens.dart';
import 'store/store_widgets.dart' show CartButton;
import 'widgets/app_theme.dart';

/// 탭 첫 화면 넷과 아래 탭. 각 탭 내용은 담당 일감에서 채운다.
/// 하위 화면은 이 위에 쌓여 아래 탭이 보이지 않는다.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// 탭마다 맨 위로 올릴 스크롤(NAV-16). 탭 내용의 세로 목록은 이 컨트롤러를 쓴다(primary).
  final _scrolls = {for (final t in AppScreen.tabs) t: ScrollController()};

  @override
  void dispose() {
    for (final c in _scrolls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _select(AppScreen tab) async {
    // 연달아 누르면 로그인 화면이 두 번 열린다.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    if (tab == appNav.tab.value) {
      final scroll = _scrolls[tab]!;
      if (scroll.hasClients) {
        scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      return;
    }
    // 홈 말고는 회원만 연다. 비회원이면 로그인한 뒤 누른 탭으로 간다(NAV-07).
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
      // 찜 탭 글자는 「찜」, 화면명은 「즐겨찾기」다(S-FVLIST).
      title: tab == AppScreen.favorites ? '즐겨찾기' : null,
      background: Colors.white,
      action: tab == AppScreen.home || tab == AppScreen.favorites
          ? const CartButton()
          : null,
      bottom: _TabBar(current: tab, onSelect: _select),
      child: IndexedStack(
        index: AppScreen.tabs.indexOf(tab),
        children: [
          for (final t in AppScreen.tabs)
            PrimaryScrollController(
              controller: _scrolls[t]!,
              child: switch (t) {
                AppScreen.home => const HomeTab(),
                // 회원이 바뀌면 앞 회원의 목록 · 검색어를 버린다.
                AppScreen.favorites => FavoritesTab(
                  key: ValueKey(MemberScope.of(context).value?.email),
                ),
                AppScreen.myPage => const MyPage(),
                _ => Center(
                  child: Text('${t.title} 준비 중', style: AppText.body),
                ),
              },
            ),
        ],
      ),
    ),
  );
}

/// 아래 탭(모든 탭 첫 화면이 함께 쓴다).
class _TabBar extends StatelessWidget {
  const _TabBar({required this.current, required this.onSelect});

  static const _icons = {
    AppScreen.home: Icons.home_outlined,
    AppScreen.favorites: Icons.star_border,
    AppScreen.orders: Icons.receipt_long_outlined,
    AppScreen.myPage: Icons.person_outline,
  };

  final AppScreen current;
  final void Function(AppScreen) onSelect;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: AppColors.tabLine)),
    ),
    child: SafeArea(
      top: false,
      // 높이가 정해져 있어 글자를 크게 하면 두 줄이 되어 넘친다.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              for (final t in AppScreen.tabs)
                Expanded(
                  child: Semantics(
                    selected: t == current,
                    button: true,
                    child: InkResponse(
                      onTap: () => onSelect(t),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _icons[t],
                            size: 22,
                            color: t == current
                                ? AppColors.ink
                                : AppColors.tabOff,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t.title,
                            style: AppText.tab.copyWith(
                              color: t == current
                                  ? AppColors.ink
                                  : AppColors.tabOff,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
