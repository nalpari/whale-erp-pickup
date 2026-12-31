import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../cart/cart_state.dart';
import '../navigation/app_nav.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/keep_words.dart';
import '../widgets/small_button.dart';
import '../widgets/top_nav.dart' as nav;

/// 머리줄 오른쪽 장바구니 — 담긴 메뉴 수량의 합을 보이고 장바구니를 연다(F-CRTEDT).
/// [round] 면 사진 위의 흰 원 안에 보인다.
class CartButton extends StatelessWidget {
  const CartButton({super.key, this.round = false});

  final bool round;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: cart,
    builder: (_, _) {
      void onTap() => appNav.push<void>(AppScreen.cart);
      return round
          ? nav.CartButton.round(count: cart.count, onTap: onTap)
          : nav.CartButton(count: cart.count, onTap: onTap);
    },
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
    // 홈 · 주소검색의 [다시 시도]와 같은 모양이다.
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.edge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            KeepWordsText(
              e.message,
              textAlign: TextAlign.center,
              style: AppText.item,
            ),
            // 없는 점포 · 메뉴는 다시 불러도 같다.
            if (e.status != 404) SmallButton.line('다시 불러오기', onTap: onRetry),
          ],
        ),
      ),
    );
  }
}
