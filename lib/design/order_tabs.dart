import 'package:flutter/material.dart';

import '../widgets/app_theme.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import 'sample_order.dart';

/// 주문내역의 상태별 칸. 명세(F-ORDLST · S-OLLIST)에는 상태 필터가 없어 따로 모았다.
/// 제외하기로 하면 이 파일과 `orders_screen.dart` 의 `_tab` 을 쓰는 곳만 고친다.
enum OrderTab {
  active('주문·제조'),
  picked('픽업완료'),
  canceled('주문취소');

  const OrderTab(this.label);

  final String label;

  static OrderTab of(SampleOrder order) => order.cancel != null
      ? canceled
      : order.step == 3
      ? picked
      : active;
}

/// 나란한 칸 세 개. 너비와 높이가 서로 같다.
class OrderTabBar extends StatelessWidget {
  const OrderTabBar({super.key, required this.tab, required this.onChanged});

  final OrderTab tab;
  final ValueChanged<OrderTab> onChanged;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [for (final t in OrderTab.values) Expanded(child: _box(t))],
    ),
  );

  Widget _box(OrderTab t) {
    final on = t == tab;
    return Tappable(
      onTap: () => onChanged(t),
      selected: on,
      child: AnimatedContainer(
        duration: AppMotion.check,
        curve: AppMotion.curve,
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.all(4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? AppColors.primary : Colors.white,
          border: Border.all(color: on ? AppColors.primary : AppColors.soft),
          borderRadius: BorderRadius.circular(8),
        ),
        child: AnimatedDefaultTextStyle(
          duration: AppMotion.check,
          curve: AppMotion.curve,
          textAlign: TextAlign.center,
          style: AppText.itemSub.copyWith(
            fontWeight: on ? FontWeight.w600 : FontWeight.w500,
            color: on ? Colors.white : AppColors.ink,
          ),
          child: KeepWordsText(t.label),
        ),
      ),
    );
  }
}
