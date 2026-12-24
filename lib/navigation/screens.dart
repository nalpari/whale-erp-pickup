/// 화면 목록(PL-NAVBCK NAV-15). 새 화면은 여기에 먼저 등록한다.
library;

/// 화면 종류(NAV-01). 종류에 따라 머리줄과 뒤로가기가 정해진다.
enum ScreenKind { tabRoot, sub, flowEnd }

enum AppScreen {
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
  terms(ScreenKind.sub, '약관 및 정책', fallback: myPage);

  const AppScreen(this.kind, this.title, {this.fallback});

  final ScreenKind kind;
  final String title;

  /// 앱 밖에서 바로 열어 돌아갈 화면이 없을 때 ← 가 여는 화면(NAV-05).
  final AppScreen? fallback;

  static const tabs = [home, favorites, orders, myPage];
}
