/// 화면 목록(PL-NAVBCK NAV-15). 새 화면은 여기에 먼저 등록한다.
library;

/// 화면 종류(NAV-01). 종류에 따라 머리줄과 뒤로가기가 정해진다.
/// 풀팝업은 X 로 닫고 아래에서 올라온다.
/// 흐름 끝은 머리줄에 ← 가 없고 기기 뒤로가기가 홈으로 간다(회원가입 완료). 주문완료는 결제 뒤 비우기로 연 것(홈)과 푸시로 바로 연 것(주문 상세)을 갈라야 한다(NAV-08 · NAV-15).
enum ScreenKind { tabRoot, sub, popup, flowEnd }

enum AppScreen {
  // 탭 첫 화면의 화면명이 아래 탭 글자다.
  home(ScreenKind.tabRoot, '홈'),
  favorites(ScreenKind.tabRoot, '찜'),
  orders(ScreenKind.tabRoot, '주문내역'),
  myPage(ScreenKind.tabRoot, '마이페이지'),
  login(ScreenKind.sub, '로그인', fallback: home),
  signUp(ScreenKind.sub, '회원가입', fallback: login),
  signUpDone(ScreenKind.flowEnd, '회원가입 완료', fallback: home),
  findAccount(ScreenKind.sub, '아이디 / 비밀번호 찾기', fallback: login),
  editInfo(ScreenKind.sub, '내정보 수정', fallback: myPage),
  withdraw(ScreenKind.sub, '회원탈퇴', fallback: myPage),
  settings(ScreenKind.sub, '환경설정', fallback: myPage),
  terms(ScreenKind.sub, '약관 및 정책', fallback: myPage),
  storeMain(ScreenKind.sub, '점포 메인', fallback: home),
  storeInfo(ScreenKind.sub, '매장정보', fallback: storeMain),
  menuDetail(ScreenKind.sub, '메뉴 상세', fallback: storeMain),
  search(ScreenKind.sub, '검색하기', fallback: home),
  cart(ScreenKind.sub, '장바구니', fallback: home),
  optionChange(ScreenKind.popup, '옵션변경', fallback: home),
  // 결제창 · 결제 확인 · 결제 실패(NAV-08). ← 없이 뒤로가기는 결제 확인 중에는 막고, 실패면 장바구니다.
  payment(ScreenKind.flowEnd, '결제', fallback: home),
  // 바로 열었을 때 갈 주문 상세는 아직 없어 홈이다(NAV-15).
  orderDone(ScreenKind.flowEnd, '주문 완료', fallback: home),
  addressSearch(ScreenKind.popup, '주소검색', fallback: home);

  const AppScreen(this.kind, this.title, {this.fallback});

  final ScreenKind kind;
  final String title;

  /// 앱 밖에서 바로 열어 돌아갈 화면이 없을 때 ← 가 여는 화면(NAV-05).
  final AppScreen? fallback;

  static const tabs = [home, favorites, orders, myPage];
}
