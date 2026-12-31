import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// 색 · 글자 값. 디자인 가이드가 나오기 전의 임시값이라 화면 코드에 직접 쓰지 않고 여기서만 바꾼다.
/// 글꼴은 Pretendard 이고 [buildAppTheme] 이 앱 전체에 적용한다.
abstract final class AppColors {
  static const primary = Color(0xFF4D4DDC);
  static const ink = Color(0xFF172236);
  static const muted = Color(0xFF667389);
  static const soft = Color(0xFFDAE1EA);
  static const page = Color(0xFFF4F6FA);
  static const fieldLine = Color(0xFFD8DDE8);
  static const error = Color(0xFFD92D43);
  static const label = Color(0xFF4B5A72);
  static const line = Color(0xFFE3E7EF);
  static const link = Color(0xFF1976D2);
  static const cardTop = Color(0xFF0C347C);
  static const cardBottom = Color(0xFF162C5E);
  static const tabLine = Color(0xFFE9EDF3);
  static const tabOff = Color(0xFFC4C7CC);

  /// 스플래시 바탕.
  static const navy = Color(0xFF384254);

  /// 기본 컴포넌트 시안의 색. 시안과 채널마다 1 안에서 같은 색은 위의 값을 쓴다
  /// (시안 #4C4DDC → primary, #182237 → ink, #DBE1EB → soft).
  static const sub = Color(0xFF526077);
  static const hint = Color(0xFF69758A);
  static const dark = Color(0xFF1A1A1A);
  static const readonly = Color(0xFFF8F9FC);
  static const segment = Color(0xFFEDF0F6);
  static const stepLine = Color(0xFFEEEEEE);
  static const stepOff = Color(0xFFCCCCCC);
  static const eye = Color(0xFFAEB3BC);
  static const mark = Color(0xFFC7CAD3);
  static const strike = Color(0xFF777777);
  static const handle = Color(0xFF808080);
  static const sheetLine = Color(0xFFEDEDED);

  /// 검색 결과 줄 사이의 선.
  static const rowLine = Color(0xFFF2F0F0);
  static const footer = Color(0xFF6F6F6F);
  static const footerStrong = Color(0xFF333333);
  static const footerLine = Color(0xFFCDCDCD);

  /// 가입 시안(Figma 4:879)의 색. 필수 표시와 입력 오류 · 흰 카드 테두리 · 「보기」 글자.
  static const alert = Color(0xFFDC2F43);
  static const cardEdge = Color(0xFFE6ECF3);
  static const view = Color(0xFF0070F0);

  /// 장바구니 시안(Figma 19:3612)의 색. 결제 버튼과 할인 금액 · 거리 · 포인트 숫자 · 지우기 바탕.
  static const pay = Color(0xFFF34A5A);
  static const distance = Color(0xFFC2570F);
  static const point = Color(0xFF4FBFFF);
  static const clear = Color(0xFFD9D9D9);

  /// 결제 실패(Figma 19:6306)의 아이콘 바탕과 주문 진행 단계(22:1534)의 색.
  static const failed = Color(0xFFF8F8F8);
  static const step = Color(0xFF2F83E4);
  static const stepNext = Color(0xFFBABFC9);

  /// 주문상세(Figma 44:1896)의 예상 픽업 시각.
  static const pickupTime = Color(0xFFE6854A);

  /// 마이페이지(Figma 45:2426) 회원 카드의 위쪽 색과 아래쪽 색. 사람 아이콘은 위쪽 색이다.
  static const member = Color(0xFF0C3579);
  static const memberEnd = Color(0xFF152D5C);

  /// 사진 위에 겹친 아이콘 바탕.
  static const shade = Color(0x59000000);

  /// 준비중 점포와 취소한 주문의 사진 위 어둠.
  static const closed = Color(0x99000000);

  /// 준비중 점포의 매장 사진 위 띠.
  static const band = Color(0xCC1A1A1A);

  /// 일시품절 메뉴를 흐리게 덮는 흰색.
  static const veil = Color(0xE6FFFFFF);

  /// 팝업 · 바텀시트 뒤 어둠.
  static const dim = Color(0x80000000);
}

/// 간격 · 모서리.
abstract final class AppSpace {
  static const side = 20.0;
  static const gap = 12.0;
  static const radius = 12.0;

  /// 디자인 가이드의 간격. 위의 값은 지금 앱 화면이 쓰고, 새 화면은 아래 값을 쓴다.
  /// 시안과 다르면 여기 값을 따른다.
  /// 화면의 좌우.
  static const edge = 22.0;

  /// 팝업과 바텀시트 안의 좌우.
  static const layer = 24.0;

  /// 나란한 버튼 사이.
  static const buttons = 8.0;

  /// 입력칸 이름과 입력칸 사이.
  static const label = 8.0;
}

abstract final class AppText {
  /// 버튼의 textStyle 처럼 테마 글자를 이어받지 않고 통째로 바꾸는 곳에는 직접 넣는다.
  static const family = 'Pretendard';

  /// 기본 컴포넌트 시안의 글자(줄 높이 1.5, 자간 -2.5%). 줄 안에서 글자가 위아래 가운데에 온다.
  /// 글자색 전환(AnimatedDefaultTextStyle)은 테마 글꼴을 물려받지 않아 글꼴을 함께 정한다.
  static const itemName = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.375,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
  static const item = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.375,
    color: AppColors.ink,
  );
  static const itemSub = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.35,
    color: AppColors.sub,
  );

  /// 점포와 메뉴의 큰 이름, 총금액.
  static const nameLarge = TextStyle(
    fontFamily: family,
    fontSize: 18,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.45,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// 묶음 안의 작은 제목.
  static const subTitle = TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.4,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );

  /// 메뉴 줄과 주문 단계.
  static const row = TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.4,
    color: AppColors.ink,
  );

  /// 레이어 팝업과 결과 없음 시안의 글자.
  static const popupTitle = TextStyle(
    fontFamily: family,
    fontSize: 18,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.45,
    fontWeight: FontWeight.w700,
    color: AppColors.dark,
  );
  static const popupBody = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.35,
    color: AppColors.dark,
  );
  static const emptyTitle = TextStyle(
    fontFamily: family,
    fontSize: 20,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// 홈의 묶음 제목과 바텀시트 제목. 결과 없음 제목과 같은 글자다.
  static const headline = emptyTitle;
  static const emptyBody = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.325,
    color: AppColors.sub,
  );

  static const title = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const tab = TextStyle(fontSize: 10);
  static const name = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const section = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const strong = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const small = TextStyle(
    fontSize: 13,
    height: 1.4,
    color: AppColors.muted,
  );
  static const badge = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  static const body = TextStyle(
    fontSize: 15,
    height: 1.45,
    color: AppColors.ink,
  );
  static const label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.label,
  );
  static const note = TextStyle(
    fontSize: 13.5,
    height: 1.5,
    color: AppColors.label,
  );
}

ThemeData buildAppTheme() => ThemeData(
  fontFamily: AppText.family,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    error: AppColors.error,
  ),
  scaffoldBackgroundColor: AppColors.page,
  visualDensity: VisualDensity.standard,
  switchTheme: SwitchThemeData(
    thumbColor: const WidgetStatePropertyAll(Colors.white),
    trackColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? AppColors.primary
          : AppColors.soft,
    ),
    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    // 켬 · 끔 모두 같은 크기의 흰 동그라미로 보인다.
    thumbIcon: const WidgetStatePropertyAll(
      Icon(Icons.circle, color: Colors.white),
    ),
  ),
  // 하위 화면은 오른쪽에서 들어오고 왼쪽으로 나간다(NAV-17).
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  ),
);
