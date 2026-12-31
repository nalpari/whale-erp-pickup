import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'format.dart';
import 'keep_words.dart';
import 'motion.dart';

/// 로고와 이름이 있는 결제수단 한 줄. 선택하면 어두운 바탕이 된다. 높이 52.
class PayBox extends StatelessWidget {
  const PayBox(
    this.text, {
    super.key,
    required this.icon,
    this.iconOn,
    required this.selected,
    required this.onTap,
  });

  final String text;

  /// `assets/icons/` 의 24 크기 로고. 원본 색으로 보인다.
  final String icon;

  /// 어두운 바탕에서 보일 로고. 없으면 [icon] 이다.
  final String? iconOn;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    selected: selected,
    child: AnimatedContainer(
      duration: AppMotion.check,
      curve: AppMotion.curve,
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? AppColors.ink : Colors.white,
        border: Border.all(color: selected ? AppColors.ink : AppColors.soft),
        borderRadius: BorderRadius.circular(8),
      ),
      // 이름 길이가 달라도 로고가 같은 자리에 온다.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 115),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            iconOn == null
                ? AppIcon(icon, size: 24)
                : Stack(
                    children: [
                      _shown(!selected, icon),
                      _shown(selected, iconOn!),
                    ],
                  ),
            Flexible(
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.check,
                curve: AppMotion.curve,
                style: AppText.item.copyWith(
                  fontWeight: FontWeight.w500,
                  color: selected ? Colors.white : AppColors.ink,
                ),
                child: KeepWordsText(text),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _shown(bool shown, String name) => AnimatedOpacity(
    opacity: shown ? 1 : 0,
    duration: AppMotion.check,
    curve: AppMotion.curve,
    child: AppIcon(name, size: 24),
  );
}

/// 왼쪽에 [결제하기], 오른쪽에 결제 금액이 있는 버튼. 높이 68. 금액이 0 이면 [onTap] 을 비워 끈다.
class PayButton extends StatelessWidget {
  const PayButton({super.key, required this.amount, required this.onTap});

  final int amount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _AmountButton(
    '결제하기',
    amount: amount,
    onTap: onTap,
    color: AppColors.pay,
    height: 68,
    side: 24,
    radius: 8,
    size: 20,
  );
}

/// 바텀시트 아래의 버튼. 왼쪽에 할 일, 오른쪽에 금액이 있다. 높이 52.
class AmountButton extends StatelessWidget {
  const AmountButton(
    this.text, {
    super.key,
    required this.amount,
    required this.onTap,
  });

  final String text;
  final int amount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _AmountButton(
    text,
    amount: amount,
    onTap: onTap,
    color: AppColors.primary,
    height: 52,
    side: 18,
    radius: 12,
    size: 18,
  );
}

class _AmountButton extends StatelessWidget {
  const _AmountButton(
    this.text, {
    required this.amount,
    required this.onTap,
    required this.color,
    required this.height,
    required this.side,
    required this.radius,
    required this.size,
  });

  final String text;
  final int amount;
  final VoidCallback? onTap;
  final Color color;
  final double height;
  final double side;
  final double radius;

  /// 왼쪽 글자 크기. 금액은 2 크다.
  final double size;

  @override
  Widget build(BuildContext context) {
    TextStyle style(double size) => AppText.headline.copyWith(
      fontSize: size,
      letterSpacing: size * -0.025,
      color: onTap == null ? AppColors.muted : Colors.white,
    );
    return Tappable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.check,
        curve: AppMotion.curve,
        constraints: BoxConstraints(minHeight: height),
        padding: EdgeInsets.symmetric(horizontal: side, vertical: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onTap == null ? AppColors.soft : color,
          borderRadius: BorderRadius.circular(radius),
        ),
        // 글자가 커서 한 줄에 들어가지 않으면 금액이 아랫줄로 간다.
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(text, style: style(size)),
              Text(won(amount), style: style(size + 2)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 결제수단 4가지(F-PAYMNT). 카드사 · 할부는 PG 결제창에서 선택한다.
enum PayMethod {
  card('신용/체크카드', 'pay_card', 'pay_card_on', 'CARD'),
  kakao('카카오페이', 'pay_kakao', 'pay_kakao_on', 'KAKAO_PAY'),
  naver('네이버페이', 'pay_naver', 'pay_naver_on', 'NAVER_PAY'),
  toss('토스페이', 'pay_toss', null, 'TOSS_PAY');

  const PayMethod(this.label, this.icon, this.iconOn, this.code);

  final String label;
  final String icon;
  final String? iconOn;

  /// 서버의 결제수단 값(`PickupPaymentMethod`).
  final String code;
}
