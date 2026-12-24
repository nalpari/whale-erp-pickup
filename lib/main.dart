import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'home_shell.dart';
import 'navigation/app_nav.dart';
import 'navigation/screen_frame.dart';
import 'navigation/screens.dart';
import 'widgets/app_theme.dart';

void main() {
  if (apiUrl.isEmpty && kReleaseMode) {
    throw StateError('PICKUP_API_URL 없이 출시용으로 빌드했습니다.');
  }
  api = ApiClient(apiUrl);
  runApp(const PickupApp());
}

class PickupApp extends StatefulWidget {
  const PickupApp({super.key});

  @override
  State<PickupApp> createState() => _PickupAppState();
}

class _PickupAppState extends State<PickupApp> {
  @override
  void initState() {
    super.initState();
    appNav.builder = _build;
  }

  // 화면을 만들면 여기에 한 줄을 더한다(docs/화면-추가.md).
  Widget _build(AppScreen screen, Object? args) => switch (screen) {
    AppScreen.home ||
    AppScreen.favorites ||
    AppScreen.orders ||
    AppScreen.myPage => const HomeShell(),
    AppScreen.storeMain ||
    AppScreen.storeInfo ||
    AppScreen.menuDetail => ScreenFrame(
      screen: screen,
      child: const Center(child: Text('준비 중', style: AppText.body)),
    ),
  };

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '웨일ERP 픽업',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    navigatorKey: appNav.navigatorKey,
    scaffoldMessengerKey: appNav.messengerKey,
    onGenerateRoute: (_) => null,
    onGenerateInitialRoutes: (_) => appNav.initialRoutes(AppScreen.home),
  );
}
