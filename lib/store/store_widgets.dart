import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../widgets/app_theme.dart';
import '../widgets/keep_words.dart';
import '../widgets/small_button.dart';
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
