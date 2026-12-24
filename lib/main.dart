import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'home/address_search_screen.dart';
import 'home_shell.dart';
import 'member/demo_member_api.dart';
import 'member/http_member_api.dart';
import 'member/member_api.dart';
import 'member/member_scope.dart';
import 'member/screens/edit_info_screen.dart';
import 'member/screens/find_account_screen.dart';
import 'member/screens/login_screen.dart';
import 'member/screens/settings_screen.dart';
import 'member/screens/sign_up_screen.dart';
import 'member/screens/withdraw_screen.dart';
import 'member/secure_token_store.dart';
import 'navigation/app_nav.dart';
import 'navigation/screens.dart';
import 'store/menu_detail_screen.dart';
import 'store/store_info_screen.dart';
import 'store/store_main_screen.dart';
import 'store/store_models.dart';
import 'widgets/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (apiUrl.isEmpty && kReleaseMode && !kIsWeb) {
    throw StateError('PICKUP_API_URL 없이 출시용으로 빌드했습니다.');
  }
  api = ApiClient(apiUrl);
  // 서버 주소가 없으면 회원 화면은 로컬 확인용으로 실행한다.
  final MemberApi memberApi = apiUrl.isEmpty
      ? DemoMemberApi()
      : HttpMemberApi(apiUrl, SecureTokenStore());
  runApp(
    PickupApp(session: MemberSession(memberApi, await memberApi.restore())),
  );
}

class PickupApp extends StatefulWidget {
  const PickupApp({super.key, required this.session});

  final MemberSession session;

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
    AppScreen.login => const LoginScreen(),
    AppScreen.signUp => const SignUpScreen(),
    AppScreen.signUpDone => const SignUpDoneScreen(),
    AppScreen.findAccount => FindAccountScreen(
      initialTab: args as FindTab? ?? FindTab.email,
    ),
    AppScreen.editInfo => const EditInfoScreen(),
    AppScreen.withdraw => const WithdrawScreen(),
    AppScreen.settings => const SettingsScreen(),
    AppScreen.terms => const TermsScreen(),
    AppScreen.storeMain => StoreMainScreen(args! as StoreArgs),
    AppScreen.storeInfo => StoreInfoScreen(args! as StoreArgs),
    AppScreen.menuDetail => MenuDetailScreen(args! as StoreArgs),
    AppScreen.addressSearch => const AddressSearchScreen(),
  };

  @override
  Widget build(BuildContext context) => MemberScope(
    session: widget.session,
    child: MaterialApp(
      title: '웨일ERP 픽업',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      navigatorKey: appNav.navigatorKey,
      onGenerateRoute: (_) => null,
      // 로그인이 유효하면 홈, 아니면 로그인 화면으로 시작한다(App slide 5). 비회원은 ← 로 홈에 가서 둘러본다.
      onGenerateInitialRoutes: (_) => appNav.initialRoutes(
        widget.session.value == null ? AppScreen.login : AppScreen.home,
      ),
    ),
  );
}
