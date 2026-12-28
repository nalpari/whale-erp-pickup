import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'keep_words.dart';

/// 주문의 진행 단계 한 줄(F-ORDLST). 지금 단계까지 색을 입히고 지금 단계만 굵다.
class OrderSteps extends StatelessWidget {
  const OrderSteps({super.key, this.current = 0});

  static const names = ['주문접수', '제조중', '제조완료', '픽업완료'];

  /// [names] 가운데 지금 단계의 자리.
  final int current;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '진행 단계 ${names.length}개 중 ${current + 1}번째, ${names[current]}',
    excludeSemantics: true,
    child: Row(
      children: [
        for (final (i, name) in names.indexed) ...[
          if (i > 0)
            // 아이콘 칸(14)이 시안의 화살표(6)보다 넓어 양옆으로 넘겨 그린다.
            SizedBox(
              width: 6,
              height: 14,
              child: OverflowBox(
                maxWidth: 14,
                child: AppIcon(
                  'step',
                  size: 14,
                  color: i - 1 <= current ? AppColors.step : AppColors.stepNext,
                ),
              ),
            ),
          Expanded(
            child: KeepWordsText(
              name,
              textAlign: TextAlign.center,
              style: AppText.item.copyWith(
                fontSize: 16,
                letterSpacing: -0.4,
                fontWeight: i == current ? FontWeight.w700 : FontWeight.w400,
                color: i <= current ? AppColors.step : AppColors.sub,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
