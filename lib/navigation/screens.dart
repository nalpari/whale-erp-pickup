/// 화면 목록(PL-NAVBCK NAV-15). 새 화면은 여기에 먼저 등록한다.
library;

/// 화면 종류(NAV-01). 종류에 따라 머리줄과 뒤로가기가 정해진다.
/// 풀팝업은 X 로 닫고 아래에서 올라온다. 흐름 끝(주문완료)은 첫 화면을 만들 때 넣는다.
/// 흐름 끝은 결제 뒤 비우기로 연 것(← 는 홈)과 푸시로 바로 연 것(← 는 주문 상세)을 갈라야 한다(NAV-08 · NAV-15).
enum ScreenKind { tabRoot, sub, popup }

enum AppScreen {
  // 탭 첫 화면의 화면명이 아래 탭 글자다.
  home(ScreenKind.tabRoot, '홈'),
  favorites(ScreenKind.tabRoot, '찜'),
  orders(ScreenKind.tabRoot, '주문내역'),
  myPage(ScreenKind.tabRoot, '마이페이지'),
  storeMain(ScreenKind.sub, '점포 메인', fallback: home),
  storeInfo(ScreenKind.sub, '매장정보', fallback: storeMain),
  menuDetail(ScreenKind.sub, '메뉴 상세', fallback: storeMain),
  search(ScreenKind.sub, '검색하기', fallback: home),
  addressSearch(ScreenKind.popup, '주소검색', fallback: home);

  const AppScreen(this.kind, this.title, {this.fallback});

  final ScreenKind kind;
  final String title;

  /// 앱 밖에서 바로 열어 돌아갈 화면이 없을 때 ← 가 여는 화면(NAV-05).
  final AppScreen? fallback;

  static const tabs = [home, favorites, orders, myPage];
}
