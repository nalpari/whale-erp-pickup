import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'motion.dart';

/// 하단 메뉴 한 칸. [icon] 은 `assets/icons/` 의 이름이다.
typedef BottomNavItem = ({String icon, String label});

/// 하단 메뉴(Figma 「Bottom Nav」). 아래 안전 영역은 쓰는 화면이 더한다.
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(item.icon, size: 24, color: color),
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
