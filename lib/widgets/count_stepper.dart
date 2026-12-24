import 'package:flutter/material.dart';

import 'app_theme.dart';

/// 「− 수량 +」(MNU-07). 누를 수 없는 쪽은 null 을 넘긴다.
class CountStepper extends StatelessWidget {
  const CountStepper({
    super.key,
    required this.count,
    required this.onMinus,
    required this.onPlus,
    this.compact = false,
    this.label = '수량',
  });

  final int count;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  /// 옵션 줄 안의 작은 모양.
  final bool compact;
  final String label;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 32.0 : 44.0;
    Widget button(IconData icon, VoidCallback? onTap, String tip) => SizedBox(
      width: size,
      height: size,
      child: IconButton(
        onPressed: onTap,
        tooltip: '$label $tip',
        padding: EdgeInsets.zero,
        iconSize: compact ? 16 : 20,
        color: AppColors.ink,
        disabledColor: AppColors.tabOff,
        icon: Icon(icon),
      ),
    );
    final number = Text(
      '$count',
      textAlign: TextAlign.center,
      style: AppText.body,
      semanticsLabel: '$label $count',
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.fieldLine),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          button(Icons.remove, onMinus, '빼기'),
          if (compact)
            SizedBox(width: 28, child: number)
          else
            Expanded(child: number),
          button(Icons.add, onPlus, '더하기'),
        ],
      ),
    );
  }
}
