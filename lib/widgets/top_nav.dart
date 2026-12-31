import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'motion.dart';

/// 화면 위 머리줄(Figma 「Top Nav」). 뒤로가기 · 제목 · 작은 버튼 · 장바구니.
/// 풀팝업은 뒤로가기 대신 오른쪽 끝에 X 를 보인다(NAV-02). [center] 면 제목이 화면 가운데에 온다.
/// 뒤로가기와 닫기는 직접 처리하지 않고 [onBack] · [onClose] 로 공통 함수를 받는다.
/// [onPhoto] 면 사진 위에 겹친다. 바탕이 투명하고 제목을 숨기며 ← 는 흰 원([RoundBack]) 안에 있다.
class TopNav extends StatelessWidget {
  const TopNav({
    super.key,
    required this.title,
    this.onBack,
    this.action,
    this.cartCount = 0,
    this.onCart,
    this.onClose,
    this.center = false,
    this.onPhoto = false,
    this.logo,
    this.namesRoute = false,
  }) : assert(onBack == null || onClose == null),
       assert(!center || onClose != null),
       assert(logo == null || (onBack == null && onClose == null));

  final String title;

  /// 없으면 뒤로가기 칸을 숨긴다.
  final VoidCallback? onBack;

  /// 제목 오른쪽의 작은 버튼 자리.
  final Widget? action;
  final int cartCount;

  /// 없으면 장바구니를 숨긴다.
  final VoidCallback? onCart;

  /// 있으면 오른쪽 끝에 X 를 보인다.
  final VoidCallback? onClose;

  /// 제목을 가운데에 놓는다. X 가 있을 때만 쓴다.
  final bool center;
  final bool onPhoto;

  /// 있으면 제목 글자 대신 가운데에 보인다(홈의 가로 로고).
  final Widget? logo;

  /// 제목을 화면 이름으로 읽게 한다(TalkBack 이 새 화면에서 읽는다). [ScreenFrame] 머리줄만 켠다.
  final bool namesRoute;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 54),
    color: onPhoto ? null : Colors.white,
    padding: EdgeInsets.only(
      left: center
          ? 18
          : onBack == null
          ? 24
          : 14,
      // X(32)는 누르는 칸(44) 가운데에 있어 6 을 빼야 여백 24 에 맞는다.
      right: onClose == null ? 24 : 18,
    ),
    child: _withLogo(
      Row(
        children: [
          if (onBack != null && onPhoto) ...[
            RoundBack(onTap: onBack!),
            const SizedBox(width: 10),
          ] else if (onBack != null) ...[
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
          // 오른쪽 X 만큼 왼쪽을 비워 제목을 화면 가운데에 맞춘다.
          if (center) const SizedBox(width: 44),
          Expanded(
            child: Semantics(
              header: true,
              namesRoute: namesRoute ? true : null,
              // 로고가 있어도 낭독기는 화면 이름([title])을 읽는다.
              label: logo != null ? title : null,
              child: logo != null
                  ? const SizedBox(height: 44)
                  : Text(
                      onPhoto ? '' : title,
                      textAlign: center ? TextAlign.center : null,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.headline,
                    ),
            ),
          ),
          ?action,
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
    ),
  );

  /// 로고는 장바구니가 있어도 화면 가운데에 온다.
  Widget _withLogo(Widget row) => logo == null
      ? row
      : Stack(
          alignment: Alignment.center,
          children: [
            row,
            ExcludeSemantics(child: logo),
          ],
        );
}

/// 사진 위의 둥근 ←. 원은 36 이고 누르는 칸은 44 다.
class RoundBack extends StatelessWidget {
  const RoundBack({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    label: '뒤로가기',
    scale: 0.9,
    child: const SizedBox.square(
      dimension: 44,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(
            dimension: 36,
            child: Center(
              child: AppIcon('back', size: 19, color: AppColors.ink),
            ),
          ),
        ),
      ),
    ),
  );
}

/// 장바구니 아이콘과 숫자. 0 이면 숫자를 숨긴다.
class CartButton extends StatelessWidget {
  const CartButton({super.key, required this.count, required this.onTap})
    : _round = false;

  /// 사진 위의 흰 원(36) 안에 보인다.
  const CartButton.round({super.key, required this.count, required this.onTap})
    : _round = true;

  final int count;
  final bool _round;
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
          Center(
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: _round
                  ? const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    )
                  : null,
              child: AppIcon(
                'cart',
                size: _round ? 19 : 26,
                color: AppColors.ink,
              ),
            ),
          ),
          Positioned(left: 23, top: 1, child: _Badge(count)),
        ],
      ),
    ),
  );
}

/// 장바구니 숫자. 바뀔 때 한 번 살짝 커졌다 돌아온다.
class _Badge extends StatelessWidget {
  const _Badge(this.count);

  final int count;

  @override
  Widget build(BuildContext context) => Bump(
    value: count,
    child: count <= 0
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
                  count > 99 ? '99+' : '$count',
                  style: const TextStyle(
                    fontSize: 10,
                    height: 1.5,
                    letterSpacing: -0.25,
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
