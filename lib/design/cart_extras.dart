/// 장바구니 시안에는 있지만 명세 1차 범위에 없는 영역. 모양만 있고 결제 금액에 영향을 주지 않는다.
/// 위젯마다 여백을 스스로 가지므로 `cart_screen.dart` 에서 그 위젯을 쓴 줄만 지우면 빠진다.
library;

import 'package:flutter/material.dart';

import '../widgets/app_icon.dart';
import '../widgets/app_theme.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/select_box.dart';
import '../widgets/select_options.dart';
import 'cart_parts.dart';
import 'store_parts.dart';

/// 포인트 할인.
class PointSection extends StatelessWidget {
  const PointSection({super.key});

  static const _number = TextStyle(
    fontWeight: FontWeight.w600,
    color: AppColors.point,
  );

  @override
  Widget build(BuildContext context) => CartSection(
    title: '포인트 할인',
    padding: const EdgeInsets.fromLTRB(22, 18.5, 22, 25),
    children: [
      _note('쿠폰/포인트/스탬프는 동시 사용할 수 없습니다.'),
      _note('쿠폰 사용 시, 쿠폰을 사용한 메뉴를 제외하고\n스탬프가 적립됩니다.'),
      const SizedBox(height: 12),
      const CartLabel('포인트'),
      const SizedBox(height: 9.5),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Expanded(child: _input()),
            Tappable(
              onTap: noop,
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '모두 사용',
                  style: AppText.itemName.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12.5),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const KeepWordsText.rich(
            TextSpan(
              text: '보유 포인트 ',
              children: [TextSpan(text: '5,000', style: _number)],
            ),
            style: AppText.itemSub,
          ),
          Container(
            width: 1,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: AppColors.clear,
          ),
          const KeepWordsText.rich(
            TextSpan(
              children: [
                TextSpan(text: '1,000', style: _number),
                TextSpan(text: '원 이상 사용가능'),
              ],
            ),
            style: AppText.itemSub,
          ),
        ],
      ),
      const SizedBox(height: 18.5),
      const ColoredBox(color: AppColors.stepLine, child: SizedBox(height: 1)),
      const SizedBox(height: 17),
      const _PointRow(),
      const SizedBox(height: 5),
      CartPair(
        '할인 금액',
        '2,800원',
        style: AppText.popupTitle.copyWith(color: AppColors.ink),
        value: AppText.popupTitle.copyWith(color: AppColors.pay),
      ),
    ],
  );

  /// 「※」 다음 줄도 글의 시작에 맞춘다.
  static Widget _note(String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('※ ', style: AppText.itemSub),
      Expanded(child: KeepWordsText(text, style: AppText.itemSub)),
    ],
  );

  static Widget _input() => Container(
    padding: const EdgeInsets.only(left: 15, right: 5),
    decoration: outlineBox(8),
    child: Row(
      children: [
        const Expanded(child: Text('0', style: AppText.item)),
        Tappable(
          onTap: noop,
          label: '포인트 지우기',
          scale: 0.9,
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.clear,
                  shape: BoxShape.circle,
                ),
                child: const AppIcon('clear_small', size: 10),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// 적립혜택.
class BenefitSection extends StatelessWidget {
  const BenefitSection({super.key});

  @override
  Widget build(BuildContext context) => const CartSection(
    title: '적립혜택',
    padding: EdgeInsets.fromLTRB(22, 18, 22, 26),
    children: [_PointRow()],
  );
}

class _PointRow extends StatelessWidget {
  const _PointRow();

  @override
  Widget build(BuildContext context) => const CartPair(
    '포인트',
    '5,000',
    style: AppText.item,
    value: AppText.itemName,
  );
}

/// 카드사와 할부. 명세에서는 PG 결제창에서 선택한다(S-PYAPPR).
class CardFields extends StatelessWidget {
  const CardFields({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 10),
    child: Column(
      spacing: 10,
      children: [
        SelectBox('현대카드', onTap: noop),
        SelectBox('일시불', onTap: noop),
      ],
    ),
  );
}

/// 「결제 수단과 입력정보를 다음에도 사용」. 켜고 끄기만 하고 저장하지 않는다.
class KeepPayment extends StatefulWidget {
  const KeepPayment({super.key});

  @override
  State<KeepPayment> createState() => _KeepPaymentState();
}

class _KeepPaymentState extends State<KeepPayment> {
  bool _on = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Align(
      alignment: Alignment.centerLeft,
      child: CheckOption(
        '결제 수단과 입력정보를 다음에도 사용',
        value: _on,
        onChanged: (on) => setState(() => _on = on),
      ),
    ),
  );
}
