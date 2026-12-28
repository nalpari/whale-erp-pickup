// 디자인 가이드 — 시안 화면을 참고용으로 모아 본다. 실제 앱과 관계없고 lib/design 과 함께 삭제한다.
//
//   flutter run -t lib/main_design.dart
import 'package:flutter/material.dart';

import 'design/screens/components.dart';
import 'design/screens/splash_screen.dart';
import 'navigation/app_nav.dart';
import 'navigation/screen_frame.dart';
import 'navigation/screens.dart';
import 'widgets/app_theme.dart';

/// 화면을 추가하면 여기에 한 줄을 넣는다.
const _designs = <(String, Widget)>[
  ('스플래시', BackScope(screen: AppScreen.search, child: SplashScreen())),
  ('컴포넌트', ComponentsPage()),
];

void main() {
  // 시안은 화면 목록(AppScreen)에 없다. 뒤로가기 규칙만 빌려 쓰려고
  // 목록은 탭 첫 화면(home), 시안은 하위 화면(search) 자리에 연다.
  appNav.builder = (screen, args) =>
      screen == AppScreen.home ? const _DesignList() : args! as Widget;
  runApp(const DesignApp());
}

class DesignApp extends StatelessWidget {
  const DesignApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '디자인 가이드',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    navigatorKey: appNav.navigatorKey,
    onGenerateRoute: (_) => null,
    onGenerateInitialRoutes: (_) => appNav.initialRoutes(AppScreen.home),
  );
}

class _DesignList extends StatelessWidget {
  const _DesignList();

  @override
  Widget build(BuildContext context) => ScreenFrame(
    screen: AppScreen.home,
    title: '디자인 가이드',
    child: ListView(
      children: [
        for (final (name, design) in _designs)
          ListTile(
            title: Text(name, style: AppText.body),
            trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
            onTap: () => appNav.push<void>(AppScreen.search, args: design),
          ),
      ],
    ),
  );
}
