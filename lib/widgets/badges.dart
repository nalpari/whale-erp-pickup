import 'package:flutter/material.dart';

import 'app_theme.dart';

/// 상품 뱃지 하나 — 이름과 BP 가 정한 색(#RRGGBB).
typedef MenuBadge = ({String name, String color});

/// 진행 중인 주문의 상태 뱃지(Figma 25:2107). 순서는 진행 단계와 같다.
const orderBadges = <MenuBadge>[
  (name: '주문접수', color: '#132F62'),
  (name: '제조중', color: '#1A9288'),
  (name: '제조완료', color: '#D05B17'),
];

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

/// 점포명 옆의 「준비중」. 시안에 없어 상품 뱃지 크기로 그린다.
class ClosedBadge extends StatelessWidget {
  const ClosedBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
    decoration: BoxDecoration(
      color: AppColors.page,
      borderRadius: BorderRadius.circular(100),
    ),
    child: Text(
      '준비중',
      style: AppText.itemSub.copyWith(
        fontSize: 12,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// 묶음 제목 옆의 개수.
class SectionCount extends StatelessWidget {
  const SectionCount(
    this.count, {
    super.key,
    this.unit = '',
    this.capped = false,
  });

  final int count;

  /// 99를 넘으면 「99+」로 보인다(검색하기).
  final bool capped;

  /// 화면 낭독기가 숫자 뒤에 읽는 단위.
  final String unit;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(100),
    ),
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Text(
        capped && count > 99 ? '99+' : '$count',
        semanticsLabel: '$count$unit',
        style: AppText.itemName.copyWith(
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    ),
  );
}
