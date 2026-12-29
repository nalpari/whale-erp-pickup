import 'package:flutter/material.dart';

import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import 'sample_stores.dart';
import 'screens/address_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/components.dart';
import 'screens/edit_info_screen.dart';
import 'screens/find_account_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/home_screen.dart' show HomeSheet;
import 'screens/home_tabs.dart';
import 'screens/leave_screen.dart';
import 'screens/login_screen.dart';
import 'screens/menu_detail_screen.dart';
import 'screens/order_detail_screen.dart';
import 'screens/order_done_screen.dart';
import 'screens/pay_failed_screen.dart';
import 'screens/receipt_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/sign_up_done_screen.dart';
import 'screens/sign_up_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/store_info_screen.dart';
import 'screens/store_screen.dart';
import 'screens/terms_screen.dart';

// 상수 목록의 원소는 상수로 쓸 수 없어 따로 적는다. samplePlaces 의 첫째 · 둘째 주소다.
const _firstPlace = '서울 서대문구 연세로5다길 22';
const _secondPlace = '경기 성남시 분당구 판교역로 146번길 20';

/// 화면을 추가하면 여기에 한 줄을 넣는다. 앞의 이름은 묶음 제목이고 null 이면 묶지 않는다.
const _designs = <(String?, List<(String, Widget)>)>[
  (
    null,
    [
      ('디자인 가이드', GuideScreen()),
      ('스플래시', BackScope(screen: AppScreen.search, child: SplashScreen())),
      ('컴포넌트', ComponentsPage()),
    ],
  ),
  (
    '로그인',
    [
      ('로그인', BackScope(screen: AppScreen.search, child: LoginSampleScreen())),
      (
        '회원가입',
        BackScope(screen: AppScreen.search, child: SignUpSampleScreen()),
      ),
      (
        '회원가입 완료',
        BackScope(screen: AppScreen.search, child: SignUpDoneSampleScreen()),
      ),
      (
        '아이디 찾기',
        BackScope(
          screen: AppScreen.search,
          child: FindAccountSampleScreen(tab: FindTab.id),
        ),
      ),
      (
        '비밀번호 찾기',
        BackScope(
          screen: AppScreen.search,
          child: FindAccountSampleScreen(tab: FindTab.password),
        ),
      ),
    ],
  ),
  (
    '홈',
    [
      (
        '홈',
        BackScope(
          screen: AppScreen.search,
          child: HomeSampleTabs(place: _firstPlace, places: samplePlaces),
        ),
      ),
      (
        '위치 설정(주소 없음)',
        BackScope(
          screen: AppScreen.search,
          child: HomeSampleTabs(sheet: HomeSheet.place),
        ),
      ),
      (
        '위치 설정(주소 있음)',
        BackScope(
          screen: AppScreen.search,
          child: HomeSampleTabs(
            place: _secondPlace,
            places: samplePlaces,
            sheet: HomeSheet.place,
          ),
        ),
      ),
      (
        '정렬 방식',
        BackScope(
          screen: AppScreen.search,
          child: HomeSampleTabs(
            place: _firstPlace,
            places: samplePlaces,
            sheet: HomeSheet.sort,
          ),
        ),
      ),
      (
        '주소검색',
        BackScope(
          screen: AppScreen.addressSearch,
          child: AddressSampleScreen(query: '판교역로 146'),
        ),
      ),
      (
        '검색하기',
        BackScope(
          screen: AppScreen.search,
          child: SearchSampleScreen(place: _firstPlace, query: '아메리카노'),
        ),
      ),
      (
        '즐겨찾기',
        BackScope(
          screen: AppScreen.search,
          child: HomeSampleTabs(
            tab: SampleTab.favorites,
            place: _firstPlace,
            places: samplePlaces,
            query: '아메리카노',
          ),
        ),
      ),
    ],
  ),
  (
    '매장',
    [
      (
        '매장',
        BackScope(
          screen: AppScreen.storeMain,
          child: StoreSampleScreen(open: true),
        ),
      ),
      (
        '매장(준비중)',
        BackScope(
          screen: AppScreen.storeMain,
          child: StoreSampleScreen(open: false),
        ),
      ),
      (
        '매장정보',
        BackScope(screen: AppScreen.storeInfo, child: StoreInfoSampleScreen()),
      ),
      (
        '메뉴상세',
        BackScope(
          screen: AppScreen.menuDetail,
          child: MenuDetailSampleScreen(),
        ),
      ),
    ],
  ),
  (
    '장바구니',
    [
      ('장바구니', BackScope(screen: AppScreen.search, child: CartSampleScreen())),
      (
        '지도',
        BackScope(
          screen: AppScreen.search,
          child: CartSampleScreen(sheet: CartSheet.map),
        ),
      ),
      (
        '옵션변경',
        BackScope(
          screen: AppScreen.search,
          child: CartSampleScreen(sheet: CartSheet.option),
        ),
      ),
      (
        '요청사항',
        BackScope(
          screen: AppScreen.search,
          child: CartSampleScreen(sheet: CartSheet.note),
        ),
      ),
      (
        '요청사항 직접 입력',
        BackScope(
          screen: AppScreen.search,
          child: CartSampleScreen(sheet: CartSheet.write),
        ),
      ),
      (
        '장바구니(비었을 때)',
        BackScope(
          screen: AppScreen.search,
          child: CartSampleScreen(lines: []),
        ),
      ),
    ],
  ),
  (
    '결제',
    [
      // 뒤로가기가 갈 곳을 화면이 직접 정한다(NAV-08).
      ('결제 실패', PayFailedSampleScreen()),
      ('결제 실패(주문 취소만)', PayFailedSampleScreen(blocked: true)),
      ('주문 완료', OrderDoneSampleScreen()),
    ],
  ),
  (
    '주문내역',
    [
      (
        '주문내역',
        BackScope(
          screen: AppScreen.search,
          child: HomeSampleTabs(
            tab: SampleTab.orders,
            place: _firstPlace,
            places: samplePlaces,
          ),
        ),
      ),
      (
        '주문내역(비었을 때)',
        BackScope(
          screen: AppScreen.search,
          child: HomeSampleTabs(
            tab: SampleTab.orders,
            place: _firstPlace,
            places: samplePlaces,
            orders: [],
          ),
        ),
      ),
      (
        '주문상세',
        BackScope(screen: AppScreen.search, child: OrderDetailSampleScreen()),
      ),
      (
        '전자영수증',
        BackScope(
          screen: AppScreen.addressSearch,
          child: ReceiptSampleScreen(),
        ),
      ),
    ],
  ),
  (
    '마이페이지',
    [
      (
        '마이페이지',
        BackScope(
          screen: AppScreen.search,
          child: HomeSampleTabs(
            tab: SampleTab.myPage,
            place: _firstPlace,
            places: samplePlaces,
          ),
        ),
      ),
      // 입력 중 뒤로가기를 화면이 직접 정한다(NAV-13).
      ('내정보 수정', EditInfoSampleScreen()),
      ('현재 비밀번호 확인', EditInfoSampleScreen(sheet: InfoSheet.check)),
      ('비밀번호 재설정', EditInfoSampleScreen(sheet: InfoSheet.reset)),
      ('회원탈퇴', LeaveSampleScreen()),
      ('회원탈퇴(진행 중인 주문)', LeaveSampleScreen(blocked: true)),
      (
        '환경설정',
        BackScope(screen: AppScreen.search, child: SettingsSampleScreen()),
      ),
      ('이용약관', BackScope(screen: AppScreen.search, child: TermsSampleScreen())),
    ],
  ),
];

/// 디자인 가이드의 본체. 시안 화면을 참고용으로 모아 본다. 화면 이동은 만들어질 때의 [appNav] 를 쓴다.
class DesignApp extends StatefulWidget {
  const DesignApp({super.key});

  @override
  State<DesignApp> createState() => _DesignAppState();
}

class _DesignAppState extends State<DesignApp> {
  @override
  void initState() {
    super.initState();
    // 시안은 화면 목록(AppScreen)에 없다. 뒤로가기 규칙만 빌려 쓰려고
    // 목록은 탭 첫 화면(home), 시안은 하위 화면(search)이나 풀팝업(addressSearch) 자리에 연다.
    appNav.builder = (screen, args) =>
        screen == AppScreen.home ? const _DesignList() : args! as Widget;
    // 고객 앱의 안내는 바꾸지 않고 가이드에서만 움직인다.
    appNav.toastMotion = true;
  }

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
    title: '화면 목록',
    child: ListView(
      children: [
        for (final (group, designs) in _designs) ...[
          if (group != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Semantics(
                header: true,
                child: Text(group, style: AppText.small),
              ),
            ),
          for (final (name, design) in designs)
            ListTile(
              // 묶음 안의 화면은 들여 써서 묶음 밖의 화면과 구분한다.
              contentPadding: EdgeInsets.only(
                left: group == null ? 16 : 32,
                right: 24,
              ),
              title: Text(name, style: AppText.body),
              trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
              onTap: () => appNav.push<void>(
                design is BackScope ? design.screen! : AppScreen.search,
                args: design,
              ),
            ),
        ],
      ],
    ),
  );
}
