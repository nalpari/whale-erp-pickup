import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'motion.dart';

/// 화면 위 머리줄(Figma 「Top Nav」). 뒤로가기 · 제목 · 장바구니.
/// 풀팝업은 뒤로가기 대신 오른쪽 끝에 X 를 보인다(NAV-02).
/// 뒤로가기와 닫기는 직접 처리하지 않고 [onBack] · [onClose] 로 공통 함수를 받는다.
class TopNav extends StatelessWidget {
  const TopNav({
    super.key,
    required this.title,
    this.onBack,
    this.cartCount = 0,
    this.onCart,
    this.onClose,
  }) : assert(onBack == null || onClose == null);

  final String title;

  /// 없으면 뒤로가기 칸을 숨긴다.
  final VoidCallback? onBack;
  final int cartCount;

  /// 없으면 장바구니를 숨긴다.
  final VoidCallback? onCart;

  /// 있으면 오른쪽 끝에 X 를 보인다.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 54),
    color: Colors.white,
    padding: EdgeInsets.only(
      left: onBack == null ? 24 : 14,
      // X(32)는 누르는 칸(44) 가운데에 있어 6 을 빼야 여백 24 에 맞는다.
      right: onClose == null ? 24 : 18,
    ),
    child: Row(
      children: [
        if (onBack != null) ...[
          Tappable(
            onTap: onBack,
            label: '뒤로가기',
            scale: 0.9,
            child: const SizedBox.square(
              dimension: 44,
              child: Center(
                child: AppIcon('back', size: 19, color: AppColors.ink),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 20,
                height: 1.5,
                leadingDistribution: TextLeadingDistribution.even,
                letterSpacing: -0.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
        if (onCart != null) CartButton(count: cartCount, onTap: onCart),
        if (onClose != null)
          Tappable(
            onTap: onClose,
            label: '닫기',
            scale: 0.9,
            child: const SizedBox.square(
              dimension: 44,
              child: Center(child: AppIcon('close', size: 32)),
            ),
          ),
      ],
    ),
  );
}

/// 장바구니 아이콘과 숫자. 0 이면 숫자를 숨긴다.
class CartButton extends StatelessWidget {
  const CartButton({super.key, required this.count, required this.onTap});

  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    label: count > 0 ? '장바구니, $count개' : '장바구니',
    child: SizedBox.square(
      dimension: 44,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Center(child: AppIcon('cart', size: 26, color: AppColors.ink)),
          Positioned(left: 23, top: 1, child: _Badge(count)),
        ],
      ),
    ),
  );
}

/// 장바구니 숫자. 바뀔 때 한 번 살짝 커졌다 돌아온다.
class _Badge extends StatefulWidget {
  const _Badge(this.count);

  final int count;

  @override
  State<_Badge> createState() => _BadgeState();
}

class _BadgeState extends State<_Badge> with SingleTickerProviderStateMixin {
  late final _bump = AnimationController(
    vsync: this,
    duration: AppMotion.badge,
  );
  late final _scale = Tween(begin: 1.0, end: AppMotion.badgeScale).animate(
    CurvedAnimation(
      parent: _bump,
      curve: AppMotion.curve,
      reverseCurve: AppMotion.curve.flipped,
    ),
  );

  @override
  void didUpdateWidget(_Badge old) {
    super.didUpdateWidget(old);
    if (old.count == widget.count || AppMotion.still(context)) return;
    // 커지는 중에 또 바뀌면 앞의 then 은 불리지 않고 지금 크기에서 이어진다.
    _bump.forward().then((_) => _bump.reverse());
  }

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: widget.count <= 0
          ? const SizedBox.shrink()
          : Container(
              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: AppColors.primary,
                border: Border.all(
                  color: Colors.white,
                  width: 2,
                  strokeAlign: BorderSide.strokeAlignOutside,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    widget.count > 99 ? '99+' : '${widget.count}',
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.5,
                      leadingDistribution: TextLeadingDistribution.even,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
