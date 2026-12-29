import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'design/design_switch.dart';
import 'home/address_search_screen.dart';
import 'home_shell.dart';
import 'navigation/app_nav.dart';
import 'navigation/screens.dart';
import 'search/search_screen.dart';
import 'store/menu_detail_screen.dart';
import 'store/store_info_screen.dart';
import 'store/store_main_screen.dart';
import 'store/store_models.dart';
import 'widgets/app_theme.dart';

void main() {
  if (apiUrl.isEmpty && kReleaseMode) {
    throw StateError('PICKUP_API_URL 없이 출시용으로 빌드했습니다.');
  }
  api = ApiClient(apiUrl);
  // 개발용 실행에만 「디자인」 버튼을 넣는다. 배포판과 profile 에는 들어가지 않는다.
  runApp(kDebugMode ? const DesignSwitch(app: PickupApp()) : const PickupApp());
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
    AppScreen.storeMain => StoreMainScreen(args! as StoreArgs),
    AppScreen.storeInfo => StoreInfoScreen(args! as StoreArgs),
    AppScreen.menuDetail => MenuDetailScreen(args! as StoreArgs),
    AppScreen.search => const SearchScreen(),
    AppScreen.addressSearch => const AddressSearchScreen(),
  };

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '웨일ERP 픽업',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    navigatorKey: appNav.navigatorKey,
    onGenerateRoute: (_) => null,
    onGenerateInitialRoutes: (_) => appNav.initialRoutes(AppScreen.home),
  );
}
