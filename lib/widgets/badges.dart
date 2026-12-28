import 'package:flutter/material.dart';

import 'app_theme.dart';

/// 상품 뱃지 하나 — 이름과 BP 가 정한 색(#RRGGBB).
typedef MenuBadge = ({String name, String color});

Color _colorOf(String hex) {
  final v = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return v == null ? AppColors.primary : Color(0xFF000000 | v);
}

/// 상품 뱃지 줄(SMN-14 · MNU-01). 메뉴 목록과 메뉴 상세가 같이 쓴다.
class Badges extends StatelessWidget {
  const Badges(this.badges, {super.key, this.tall = false});

  final List<MenuBadge> badges;

  /// Figma 「Store_price」의 뱃지. 높이 20, 글자 12.
  final bool tall;

  /// 이름과 관계없이 600 이다. 시안의 한글 뱃지는 500 이지만 오너 결정으로 맞췄다.
  static final _tallText = AppText.itemSub.copyWith(
    fontSize: 12,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  /// 시안의 여백은 8 이지만 글자 칸이 실제 글자보다 넓다. 그 차이를 더해야
  /// 너비가 시안(신메뉴 47 · HOT 41 · ICE 35)과 같다. 한글은 600 이어도 글자 너비가 500 과 같다.
  static EdgeInsets _tallPadding(String name) => EdgeInsets.symmetric(
    horizontal: name.contains(RegExp('[가-힣]')) ? 8.4 : 8.6,
    vertical: 1,
  );

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    runSpacing: 4,
    children: [
      for (final b in badges)
        DecoratedBox(
          decoration: BoxDecoration(
            color: _colorOf(b.color),
            borderRadius: BorderRadius.circular(tall ? 100 : 10),
          ),
          child: Padding(
            padding: tall
                ? _tallPadding(b.name)
                : const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            child: Text(b.name, style: tall ? _tallText : AppText.badge),
          ),
        ),
    ],
  );
}
