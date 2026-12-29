import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/format.dart';
import '../widgets/top_nav.dart' as nav;

/// 머리줄 오른쪽 장바구니. 장바구니 화면은 주문 쪽 일감에서 만든다.
/// [round] 면 사진 위의 흰 원 안에 보인다.
class CartButton extends StatelessWidget {
  const CartButton({super.key, this.round = false});

  final bool round;

  @override
  Widget build(BuildContext context) {
    void onTap() => appNav.toast('장바구니는 준비 중입니다.');
    return round
        ? nav.CartButton.round(count: 0, onTap: onTap)
        : nav.CartButton(count: 0, onTap: onTap);
  }
}

/// 가격 — 프로모션이 더 쌀 때만 취소선 판매가를 함께(SMN-04 · MNU-02).
class PriceText extends StatelessWidget {
  const PriceText(this.price, this.listPrice, {super.key});

  final int price;
  final int? listPrice;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: won(price), style: AppText.strong),
        if (listPrice != null) ...[
          const TextSpan(text: ' '),
          TextSpan(
            text: won(listPrice!),
            style: AppText.small.copyWith(
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ],
      ],
    ),
  );
}

/// 불러오기 · 실패 · 다시 시도. 화면 셋이 같이 쓴다.
class Loading<T> extends StatelessWidget {
  const Loading({
    super.key,
    required this.data,
    required this.error,
    required this.onRetry,
    required this.builder,
  });

  final T? data;
  final ApiException? error;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (d != null) return builder(d);
    final e = error;
    if (e == null) return const Center(child: CircularProgressIndicator());
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.side),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(e.message, style: AppText.body, textAlign: TextAlign.center),
            // 없는 점포 · 메뉴는 다시 불러도 같다.
            if (e.status != 404) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: 160,
                child: AppButton.outline('다시 불러오기', onTap: onRetry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
