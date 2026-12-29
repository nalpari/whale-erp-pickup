import 'dart:math' show max;

import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/format.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/order_steps.dart';
import '../../widgets/top_nav.dart';
import '../drink.dart';
import '../sample_order.dart';
import '../store_parts.dart';
import 'home_tabs.dart';
import 'order_detail_screen.dart';

/// 주문 완료(Figma 22:1534). 모양과 문구는 시안, 동작과 픽업번호 표기는 명세(S-OCDONE · ORD-16 · NAV-08)를 따른다.
/// 목록에서 바로 열면 시안의 예시 값을 보인다.
class OrderDoneSampleScreen extends StatelessWidget {
  const OrderDoneSampleScreen({super.key, this._order});

  final SampleOrder? _order;
  SampleOrder get order => _order ?? sampleOrder;

  static const _line = BorderSide(color: AppColors.tabLine);

  // 화면 종류를 넘기지 않아 iOS 왼쪽 끝 밀기가 꺼진다(NAV-14).
  @override
  Widget build(BuildContext context) => BackScope(
    onBack: openHome,
    child: SampleFrame(
      header: const TopNav(title: '주문 완료'),
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _top(),
                const ColoredBox(
                  color: AppColors.page,
                  child: SizedBox(height: 10),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.edge,
                    25,
                    AppSpace.edge,
                    17,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(top: _line, bottom: _line),
                  ),
                  child: const OrderSteps(),
                ),
                _info(),
                const Spacer(),
                _buttons(context),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _top() => Container(
    // 시안의 선은 여백 안에 있어 아래 여백 42 에서 1 을 뺀다.
    padding: const EdgeInsets.fromLTRB(AppSpace.edge, 22, AppSpace.edge, 41),
    decoration: const BoxDecoration(border: Border(bottom: _line)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: const KeepWordsText('주문을 보냈어요', style: AppText.headline),
        ),
        KeepWordsText(
          '매장에서 접수하면 알림으로 알려드려요.',
          style: AppText.item.copyWith(color: AppColors.sub),
        ),
        const SizedBox(height: 32),
        Row(
          spacing: 28,
          children: [
            Container(
              width: 114,
              height: 114,
              decoration: BoxDecoration(
                color: AppColors.page,
                borderRadius: BorderRadius.circular(38),
              ),
              child: SampleDrink(order.photo, height: 100),
            ),
            Expanded(child: _pickup()),
          ],
        ),
      ],
    ),
  );

  Widget _pickup() {
    // 줄 높이가 1.5 면 세 줄이 사진(114)보다 높아진다.
    final label = AppText.row.copyWith(height: 1.25);
    // 시안은 글 앞의 빈칸 세 개로 숫자와 왼쪽을 맞췄다.
    const indent = EdgeInsets.only(left: 10);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: indent,
            child: Text(
              '픽업번호',
              style: label.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(height: 6),
          // 네 자리이거나 글자를 키우면 칸에 맞게 줄어든다.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '#${order.number}',
              style: AppText.headline.copyWith(
                fontSize: 72,
                height: 0.75,
                letterSpacing: -1.8,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: indent,
            child: KeepWordsText(
              pickupNotice(order.minutes),
              style: label.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.distance,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _info() => Container(
    padding: const EdgeInsets.fromLTRB(AppSpace.edge, 24, AppSpace.edge, 23),
    decoration: const BoxDecoration(border: Border(bottom: _line)),
    child: Column(
      spacing: 8,
      children: [
        _row('매장', order.store),
        _row('주문 메뉴', order.summary),
        _row('결제 금액', won(order.paid), bold: true),
      ],
    ),
  );

  static Widget _row(String name, String value, {bool bold = false}) =>
      MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(name, style: AppText.item.copyWith(color: AppColors.sub)),
            Expanded(
              child: KeepWordsText(
                value,
                textAlign: TextAlign.right,
                style: bold
                    ? AppText.item.copyWith(fontWeight: FontWeight.w700)
                    : AppText.item,
              ),
            ),
          ],
        ),
      );

  Widget _buttons(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      AppSpace.edge,
      24,
      AppSpace.edge,
      max(32, MediaQuery.paddingOf(context).bottom),
    ),
    child: Row(
      spacing: AppSpace.buttons,
      children: [
        Expanded(
          child: AppButton.look('홈으로', ButtonLook.line, onTap: openHome),
        ),
        Expanded(
          child: AppButton.look(
            '주문 상세 보기',
            ButtonLook.active,
            onTap: () => openPlacedOrder(order),
          ),
        ),
      ],
    ),
  );
}
