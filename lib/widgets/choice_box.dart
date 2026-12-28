import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'motion.dart';

/// 여러 개 중 하나를 선택하는 네모 칸(장바구니의 예상 픽업시간). 보이는 높이는 43, 누르는 칸은 47 이다.
class ChoiceBox extends StatelessWidget {
  const ChoiceBox(
    this.text, {
    super.key,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    selected: selected,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: AnimatedContainer(
        duration: AppMotion.check,
        curve: AppMotion.curve,
        constraints: const BoxConstraints(minHeight: 43),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: selected ? AppColors.ink : AppColors.soft),
          borderRadius: BorderRadius.circular(3),
        ),
        child: AnimatedDefaultTextStyle(
          duration: AppMotion.check,
          curve: AppMotion.curve,
          style: AppText.item.copyWith(
            fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
            color: selected ? AppColors.ink : AppColors.sub,
          ),
          child: Text(text),
        ),
      ),
    ),
  );
}
