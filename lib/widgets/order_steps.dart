import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'format.dart';
import 'keep_words.dart';

/// 주문의 진행 단계 한 줄(F-ORDLST). 지금 단계까지 색을 입히고 지금 단계만 굵다.
/// 취소한 주문은 모두 회색이다.
class OrderSteps extends StatelessWidget {
  const OrderSteps({
    super.key,
    this.current = 0,
    this.times = const [],
    this.canceled = false,
  });

  static const names = ['주문접수', '제조중', '제조완료', '픽업완료'];

  /// [names] 가운데 지금 단계의 자리.
  final int current;

  /// 단계마다 이름 아래에 보일 시각. 아직 오지 않은 단계는 넣지 않는다.
  final List<DateTime> times;
  final bool canceled;

  bool _reached(int i) => !canceled && i <= current;

  static final _name = AppText.item.copyWith(fontSize: 16, letterSpacing: -0.4);

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: [
      canceled
          ? '주문취소'
          : '진행 단계 ${names.length}개 중 ${current + 1}번째, ${names[current]}',
      for (final (i, at) in times.indexed) '${names[i]} ${clock(at)}',
    ].join(', '),
    excludeSemantics: true,
    child: Row(
      crossAxisAlignment: times.isEmpty
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        for (final (i, name) in names.indexed) ...[
          if (i > 0)
            // 아이콘 칸(14)이 시안의 화살표(6)보다 넓어 양옆으로 넘겨 그린다.
            SizedBox(
              width: 6,
              // 시각이 있으면 화살표를 이름 줄의 가운데에 놓는다.
              height: times.isEmpty
                  ? 14
                  : MediaQuery.textScalerOf(context).scale(_name.fontSize!) *
                        _name.height!,
              child: OverflowBox(
                maxWidth: 14,
                child: AppIcon(
                  'step',
                  size: 14,
                  color: _reached(i - 1) ? AppColors.step : AppColors.stepNext,
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                KeepWordsText(
                  name,
                  textAlign: TextAlign.center,
                  style: _name.copyWith(
                    fontWeight: i == current && !canceled
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: _reached(i) ? AppColors.step : AppColors.sub,
                  ),
                ),
                if (i < times.length)
                  Text(
                    clock(times[i]),
                    style: AppText.emptyBody.copyWith(
                      color: _reached(i) ? AppColors.step : AppColors.sub,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
