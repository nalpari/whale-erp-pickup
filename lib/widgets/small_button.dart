import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'keep_words.dart';
import 'motion.dart';

/// 높이 30 의 작은 버튼. 누르는 칸은 44 다. [onTap] 이 없으면 눌리지 않는다.
class SmallButton extends StatelessWidget {
  const SmallButton(
    this.text, {
    super.key,
    required this.onTap,
    required this.color,
    required this.border,
    this.back = Colors.white,
    this.radius = 80,
    this.weight = FontWeight.w500,
    this.padding = _padding,
  });

  static const _padding = EdgeInsets.fromLTRB(11, 4, 11, 3);

  /// 바텀시트 제목 오른쪽의 버튼(시안 「수정」).
  const SmallButton.line(this.text, {super.key, required this.onTap})
    : color = AppColors.ink,
      border = AppColors.soft,
      back = Colors.white,
      radius = 8,
      weight = FontWeight.w600,
      padding = _padding;

  final String text;
  final VoidCallback? onTap;
  final Color color;
  final Color border;
  final Color back;
  final double radius;
  final FontWeight weight;

  /// 테두리(1) 안쪽 여백.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 30),
          padding: padding,
          decoration: BoxDecoration(
            color: back,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: KeepWordsText(
            text,
            style: AppText.itemSub.copyWith(color: color, fontWeight: weight),
          ),
        ),
      ),
    ),
  );
}
