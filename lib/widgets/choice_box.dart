import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'keep_words.dart';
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

/// 여러 개를 선택하는 넓은 칸(회원탈퇴의 탈퇴 이유, Figma 46:3391). 다시 누르면 선택이 풀린다.
/// 시안에 선택한 모양이 없어 테두리와 글자를 파란색으로 바꾸고 오른쪽에 체크를 보인다.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow(
    this.text, {
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      checked: value,
      child: Tappable(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: AppMotion.check,
          curve: AppMotion.curve,
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: value ? AppColors.primary : AppColors.soft,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: AnimatedDefaultTextStyle(
                  duration: AppMotion.check,
                  curve: AppMotion.curve,
                  style: AppText.item.copyWith(
                    color: value ? AppColors.primary : AppColors.ink,
                  ),
                  child: KeepWordsText(text),
                ),
              ),
              FadeMark(
                visible: value,
                child: const AppIcon(
                  'check',
                  size: 14,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
