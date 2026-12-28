import 'dart:math' show max;

import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'motion.dart';

/// 하단 메뉴 한 칸. [icon] 은 `assets/icons/` 의 이름이다.
typedef BottomNavItem = ({String icon, String label});

/// 하단 메뉴(Figma 「Bottom Nav」). 글자 아래 여백은 시안 값과 기기의 아래 안전 영역 가운데 큰 쪽이다.
/// 안전 영역을 여기서 쓰므로 바깥에서 SafeArea 로 더하지 않는다.
class BottomNav extends StatelessWidget {
  const BottomNav({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
  });

  final List<BottomNavItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: AppColors.tabLine)),
    ),
    child: LayoutBuilder(
      builder: (context, box) {
        // 아이콘이 정수 자리에 오게 칸 너비를 짝수로 맞춘다.
        final width = (box.maxWidth / items.length / 2).floor() * 2.0;
        final left = ((box.maxWidth - width * items.length) / 2)
            .floorToDouble();
        return Padding(
          padding: EdgeInsets.only(left: left),
          child: Row(
            children: [
              for (final (i, item) in items.indexed)
                SizedBox(
                  width: width,
                  child: Tappable(
                    onTap: () => onChanged(i),
                    selected: i == index,
                    scale: 0.96,
                    child: _Item(item, on: i == index),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item(this.item, {required this.on});

  final BottomNavItem item;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final color = on ? AppColors.dark : AppColors.tabOff;
    // 글자 줄 높이에 든 아래 여백 4 를 뺀다. 시안의 13 은 9 + 4 다.
    final bottom = max(9.0, MediaQuery.paddingOf(context).bottom - 4);
    return Padding(
      padding: EdgeInsets.fromLTRB(4, 10, 4, bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 새로 선택된 아이콘만 한 번 커진다.
          Bump(
            value: on,
            enabled: on,
            child: AppIcon(item.icon, size: 24, color: color),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedDefaultTextStyle(
              duration: AppMotion.menu,
              curve: AppMotion.curve,
              style: TextStyle(
                fontFamily: AppText.family,
                fontSize: 10,
                height: 1.5,
                leadingDistribution: TextLeadingDistribution.even,
                letterSpacing: -0.25,
                fontWeight: FontWeight.w500,
                color: color,
              ),
              child: Text(item.label, maxLines: 1),
            ),
          ),
        ],
      ),
    );
  }
}
