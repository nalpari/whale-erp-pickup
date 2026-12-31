import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'cart/cart_screen.dart';
import 'cart/cart_state.dart';
import 'cart/option_change_screen.dart';
import 'cart/order_done_screen.dart';
import 'cart/payment_screen.dart';
import 'design/design_switch.dart';
import 'favorites/favorite_state.dart';
import 'home/address_search_screen.dart';
import 'home/location_consent.dart';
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
import 'search/search_screen.dart';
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
  // 서버 주소가 없으면 회원 화면은 로컬 확인용으로 실행한다.
  final MemberApi memberApi = apiUrl.isEmpty
      ? DemoMemberApi()
      : HttpMemberApi(apiUrl, SecureTokenStore());
  api = ApiClient(apiUrl, accessToken: memberApi.accessToken);
  final app = PickupApp(
    session: MemberSession(memberApi, await memberApi.restore()),
  );
  // 개발용 실행에만 「디자인」 버튼을 넣는다. 배포판과 profile 에는 들어가지 않는다.
  runApp(kDebugMode ? DesignSwitch(app: app) : app);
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
    locationConsent = _consent = LocationConsent(widget.session);
    _email = widget.session.value?.email;
    widget.session.addListener(_onMember);
    cart.start(member: widget.session.value != null);
  }

  String? _email;
  late final LocationConsent _consent;

  /// 회원이 바뀌면 앞 회원의 찜을 버린다.
  void _onMember() {
    final email = widget.session.value?.email;
    if (email == _email) return;
    _email = email;
    favorites.clear();
    // 로그인하면 기기 장바구니를 서버로 옮기고, 로그아웃하면 빈 장바구니로 시작한다(F-CRTEDT).
    cart.memberChanged(member: email != null);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onMember);
    _consent.dispose();
    super.dispose();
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
    AppScreen.search => const SearchScreen(),
    AppScreen.addressSearch => const AddressSearchScreen(),
    AppScreen.cart => const CartScreen(),
    AppScreen.optionChange => OptionChangeScreen(args! as OptionChangeArgs),
    AppScreen.payment => PaymentScreen(args! as PaymentArgs),
    AppScreen.orderDone => OrderDoneScreen(args! as OrderDoneArgs),
  };

  @override
  Widget build(BuildContext context) => MemberScope(
    session: widget.session,
    child: MaterialApp(
      title: '웨일ERP 픽업',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      navigatorKey: appNav.navigatorKey,
      navigatorObservers: [appNav.gate],
      builder: appNav.gated,
      onGenerateRoute: (_) => null,
      // 로그인이 유효하면 홈, 아니면 로그인 화면으로 시작한다(App slide 5). 비회원은 ← 로 홈에 가서 둘러본다.
      onGenerateInitialRoutes: (_) => appNav.initialRoutes(
        widget.session.value == null ? AppScreen.login : AppScreen.home,
      ),
    ),
  );
}
