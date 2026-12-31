import 'dart:math';

import 'package:flutter/material.dart';

import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/format.dart';
import '../widgets/keep_words.dart';
import 'payment_api.dart';
import 'payment_screen.dart';

/// 주문완료가 받는 값 — 승인된 주문과 주문 요약.
typedef OrderDoneArgs = ({PaidOrder paid, OrderSummary summary});

/// 주문완료(S-OCDONE · NAV-08) — 픽업번호 · 점포명 · 주문 상품(대표 메뉴 외 N건) · 결제 금액. 모양은 시안, 문구는 명세다.
/// 결제 뒤 이동 기록을 비우고 열어 뒤로가기는 홈이다.
class OrderDoneScreen extends StatelessWidget {
  const OrderDoneScreen(this.args, {super.key});

  final OrderDoneArgs args;

  /// 「대표 메뉴 외 N건」 — N = 전체 수량 − 1(App slide 50).
  String get _menus {
    final s = args.summary;
    final rest = s.count - 1;
    return rest > 0 ? '${s.firstMenu} 외 $rest건' : s.firstMenu;
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(
    screen: AppScreen.orderDone,
    background: Colors.white,
    child: CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_top(), _info(), const Spacer(), _buttons(context)],
          ),
        ),
      ],
    ),
  );

  static const _line = BorderSide(color: AppColors.tabLine);

  Widget _top() => Container(
    padding: const EdgeInsets.fromLTRB(AppSpace.edge, 22, AppSpace.edge, 41),
    decoration: const BoxDecoration(border: Border(bottom: _line)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: const KeepWordsText('주문이 완료되었습니다', style: AppText.headline),
        ),
        const SizedBox(height: 32),
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '픽업번호',
                style: AppText.row.copyWith(
                  height: 1.25,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              // 앞자리 0 없이 크게(PL ORD-16). 글자를 키우면 칸에 맞게 줄어든다.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '#${args.paid.pickupNumber}',
                  style: AppText.headline.copyWith(
                    fontSize: 72,
                    height: 0.75,
                    letterSpacing: -1.8,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _info() => Container(
    padding: const EdgeInsets.fromLTRB(AppSpace.edge, 24, AppSpace.edge, 23),
    decoration: const BoxDecoration(border: Border(bottom: _line)),
    child: Column(
      spacing: 8,
      children: [
        if (args.summary.storeName.isNotEmpty)
          _row('매장', args.summary.storeName),
        _row('주문 메뉴', _menus),
        _row('결제 금액', won(args.summary.amount), bold: true),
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
          child: AppButton.look(
            '홈으로',
            ButtonLook.line,
            onTap: () => appNav.goTab(AppScreen.home),
          ),
        ),
        // 주문 상세는 아직 없어 주문내역 탭으로 간다.
        Expanded(
          child: AppButton.look(
            '주문내역 보기',
            ButtonLook.active,
            onTap: () => appNav.goTab(AppScreen.orders),
          ),
        ),
      ],
    ),
  );
}
