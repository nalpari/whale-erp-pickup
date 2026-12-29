import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// 색 · 글자 값. 디자인 가이드가 나오기 전의 임시값이라 화면 코드에 직접 쓰지 않고 여기서만 바꾼다.
/// 글꼴은 기기 기본 글꼴이다.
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

  /// 사진 위에 겹친 아이콘 바탕.
  static const shade = Color(0x59000000);
}

/// 간격 · 모서리.
abstract final class AppSpace {
  static const side = 20.0;
  static const gap = 12.0;
  static const radius = 12.0;
}

abstract final class AppText {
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
