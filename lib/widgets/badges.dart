import 'package:flutter/material.dart';

import 'app_theme.dart';

/// 상품 뱃지 하나 — 이름과 BP 가 정한 색(#RRGGBB).
typedef MenuBadge = ({String name, String color});

/// 상품 뱃지 줄(SMN-14 · MNU-01). 메뉴 목록과 메뉴 상세가 같이 쓴다.
class Badges extends StatelessWidget {
  const Badges(this.badges, {super.key});

  final List<MenuBadge> badges;

  static Color colorOf(String hex) {
    final v = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    return v == null ? AppColors.primary : Color(0xFF000000 | v);
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    runSpacing: 4,
    children: [
      for (final b in badges)
        DecoratedBox(
          decoration: BoxDecoration(
            color: colorOf(b.color),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            child: Text(b.name, style: AppText.badge),
          ),
        ),
    ],
  );
}
