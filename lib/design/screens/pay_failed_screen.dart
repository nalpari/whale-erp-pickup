import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/top_nav.dart';
import '../store_parts.dart';
import 'cart_screen.dart';

/// 결제 실패(Figma 19:6306). 모양과 문구는 시안, 동작은 명세(S-PYFAIL)를 따른다.
class PayFailedSampleScreen extends StatefulWidget {
  const PayFailedSampleScreen({super.key, this.blocked = false});

  /// 승인 직전 확인에서 막혔다. 같은 장바구니로는 다시 막히므로 [주문 취소]만 있다.
  final bool blocked;

  @override
  State<PayFailedSampleScreen> createState() => _PayFailedSampleScreenState();
}

class _PayFailedSampleScreenState extends State<PayFailedSampleScreen> {
  /// [다시 결제하기]의 남은 횟수. 한 주문에서 3번까지이고 시안은 한 번 쓴 상태다.
  int _left = 2;

  /// 장바구니로 간다. 선택했던 예상 픽업시간은 유지된다(S-PRTIME).
  void _toCart({bool toPay = false}) => appNav.replace(
    AppScreen.search,
    args: BackScope(
      screen: AppScreen.search,
      child: CartSampleScreen(minutes: 5, toPay: toPay),
    ),
  );

  @override
  Widget build(BuildContext context) => BackScope(
    screen: AppScreen.search,
    onBack: _toCart,
    child: SampleFrame(
      header: const TopNav(title: '결제 실패'),
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.edge,
                24,
                AppSpace.edge,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 290),
                  child: _content(),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _content() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      EmptyView(
        icon: 'pay_failed',
        circle: AppColors.failed,
        title: '결제가 승인되지 않았어요',
        message: widget.blocked
            ? '일시품절된 메뉴가 있어요.'
            : '카드사에서 일시적인 오류가 났어요.\n다시 시도하거나 다른 결제 수단을 선택해 주세요.',
      ),
      const SizedBox(height: 48),
      if (!widget.blocked) ...[
        const _Answer([('카드사 응답', '한도 초과 (현대카드)'), ('PG 코드', '3011')]),
        const SizedBox(height: 15),
        AppButton.look(
          '다시 결제하기 (남은 횟수 $_left회)',
          ButtonLook.pay,
          onTap: _left > 0 ? () => setState(() => _left--) : null,
        ),
        const SizedBox(height: 8),
        AppButton.look(
          '다른 수단으로 결제',
          ButtonLook.active,
          onTap: () => _toCart(toPay: true),
        ),
        const SizedBox(height: 8),
      ],
      AppButton.look('주문 취소', ButtonLook.line, onTap: _toCart),
    ],
  );
}

/// 카드사와 PG 가 준 값. 바꾸지 않고 그대로 보인다.
class _Answer extends StatelessWidget {
  const _Answer(this.rows);

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.page,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      spacing: 12,
      children: [
        for (final (name, value) in rows)
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 24,
              children: [
                // 글자를 키워도 두 줄의 값이 같은 자리에서 시작한다.
                SizedBox(
                  width: MediaQuery.textScalerOf(context).scale(15) / 15 * 68,
                  child: Text(
                    name,
                    style: AppText.item.copyWith(color: AppColors.sub),
                  ),
                ),
                Expanded(child: KeepWordsText(value, style: AppText.itemName)),
              ],
            ),
          ),
      ],
    ),
  );
}
