import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/format.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/order_steps.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/refresh_button.dart';
import '../../widgets/top_nav.dart';
import '../cart_parts.dart';
import '../sample_cart.dart';
import '../sample_options.dart';
import '../sample_order.dart';
import '../store_parts.dart';
import 'home_tabs.dart';

/// 주문 완료의 [주문 상세 보기]. ← 는 주문내역이다(NAV-08).
void openPlacedOrder(SampleOrder order) => appNav.replace(
  AppScreen.search,
  args: BackScope(
    screen: AppScreen.search,
    onBack: () => openOrders(order),
    child: OrderDetailSampleScreen(order: order),
  ),
);

/// 주문상세(Figma 44:1896). 모양과 문구는 시안, 픽업번호 표기와 옵션 줄과 취소 결과는
/// 명세(S-ODVIEW · ORD-16)를 따른다. 목록에서 바로 열면 시안의 예시 값을 보인다.
class OrderDetailSampleScreen extends StatelessWidget {
  const OrderDetailSampleScreen({super.key, this._order});

  final SampleOrder? _order;
  SampleOrder get order => _order ?? sampleDetail;

  static const _line = BorderSide(color: AppColors.tabLine);
  static final _strong = AppText.itemName.copyWith(
    fontSize: 18,
    letterSpacing: -0.45,
    fontWeight: FontWeight.w700,
  );
  static final _sub = AppText.item.copyWith(color: AppColors.sub);

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: TopNav(title: '주문 상세 내역', onBack: appNav.back),
    sections: [
      _number(),
      _progress(),
      if (order.cancel case final cancel?) _canceled(cancel),
      _titled(
        '예상 픽업 시간',
        KeepWordsText.rich(
          TextSpan(
            children: [
              TextSpan(
                text: clock(order.pickupAt),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.pickupTime,
                ),
              ),
              const TextSpan(text: '에 픽업합니다.'),
            ],
          ),
          style: AppText.item,
        ),
      ),
      // 고객이 입력한 글이라 단어 단위 줄바꿈을 쓰지 않는다. 없으면 빈칸이다(S-ODVIEW).
      _titled('요청 사항', Text(order.note, style: AppText.item)),
      _box(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, line) in order.lines.indexed) ...[
              if (i > 0)
                const ColoredBox(
                  color: AppColors.tabLine,
                  child: SizedBox(height: 1),
                ),
              _Menu(line),
            ],
          ],
        ),
      ),
      _box(
        Column(
          children: [
            _amount('주문금액', AppColors.ink),
            const ColoredBox(
              color: AppColors.tabLine,
              child: SizedBox(height: 1, width: double.infinity),
            ),
            _amount('결제 금액', AppColors.pay),
          ],
        ),
      ),
      _box(
        bottom: false,
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 27),
          child: KeepWordsText(
            '제조를 마친 메뉴는 1시간 동안 보관하고, 시간이 지나면 위생과 안전을 위해 폐기해요. '
            '고객 사정으로 받아 가지 않은 메뉴는 다시 만들거나 환불해 드릴 수 없어요.',
            style: _sub.copyWith(height: 1.4),
          ),
        ),
      ),
    ],
  );

  /// 위아래 선이 있는 흰 묶음.
  static Widget _box(Widget child, {bool bottom = true}) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border(top: _line, bottom: bottom ? _line : BorderSide.none),
    ),
    child: child,
  );

  static Widget _titled(String title, Widget child) => _box(
    Padding(
      padding: const EdgeInsets.fromLTRB(24, 23, 24, 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Semantics(
            header: true,
            child: KeepWordsText(title, style: AppText.headline),
          ),
          child,
        ],
      ),
    ),
  );

  Widget _number() => Container(
    // 누르는 칸(44)이 아이콘(24)보다 넓어 오른쪽 여백 22 에서 10 을 뺀다.
    padding: const EdgeInsets.fromLTRB(22, 8, 12, 7),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: _line),
    ),
    child: Row(
      children: [
        Expanded(
          child: KeepWordsText.rich(
            TextSpan(
              text: '픽업번호: ',
              children: [
                TextSpan(text: '#${order.number}', style: _strong),
                if (order.cancel != null) const TextSpan(text: ' (주문취소)'),
              ],
            ),
            style: AppText.item,
          ),
        ),
        RefreshButton(onTap: noop),
      ],
    ),
  );

  Widget _progress() => _box(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 25, 22, 0),
          child: OrderSteps(
            current: order.step,
            times: order.times,
            canceled: order.cancel != null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 43, 24, 23),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PlaceName(order.store, style: _strong),
              const SizedBox(height: 4),
              KeepWordsText('결제 완료일 : ${dateClock(order.paidAt)}', style: _sub),
              KeepWordsText('주문번호 : ${order.no}', style: _sub),
              const SizedBox(height: 22),
              // 전자영수증 화면은 시안이 없어 누르는 반응만 있다.
              AppButton.look('영수증 보기', ButtonLook.line, onTap: noop),
            ],
          ),
        ),
      ],
    ),
  );

  /// 취소 결과(S-ODVIEW). 시안이 없어 예상 픽업 시간과 같은 모양으로 보인다.
  static Widget _canceled(SampleCancel cancel) => _titled(
    '주문취소',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cancel.reason case final reason?)
          KeepWordsText(reason, style: AppText.item),
        KeepWordsText(
          cancel.refunded ? '환불 완료' : '환불 처리 중',
          style: AppText.itemName,
        ),
      ],
    ),
  );

  Widget _amount(String name, Color color) {
    final style = _strong.copyWith(color: color);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 17, 24, 16),
      child: CartPair(name, won(order.amount), style: style, value: style),
    );
  }
}

/// 메뉴 한 줄과 그 옵션. 금액은 단가 × 수량이다(S-ODVIEW).
class _Menu extends StatelessWidget {
  const _Menu(this.line);

  final SampleCartLine line;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 10),
        child: _Priced(
          name: KeepWordsText(
            line.name,
            style: OrderDetailSampleScreen._strong,
          ),
          prices: [
            won(line.price),
            '${line.count}개',
            won(line.price * line.count),
          ],
          style: OrderDetailSampleScreen._strong,
        ),
      ),
      if (line.options.isNotEmpty)
        Container(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 17),
          decoration: const BoxDecoration(
            border: Border(top: OrderDetailSampleScreen._line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [for (final o in line.options) _option(o)],
          ),
        ),
    ],
  );

  /// 금액이 0 이면 이름만 보인다. 옵션 수량은 이름 뒤에 붙이고 수량 칸은 메뉴 수량이다.
  Widget _option(SamplePicked option) {
    final many = option.count ?? 1;
    return _Priced(
      name: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Container(
            width: 4,
            height: 4,
            margin: const EdgeInsets.only(top: 10),
            decoration: const BoxDecoration(
              color: AppColors.stepOff,
              shape: BoxShape.circle,
            ),
          ),
          Flexible(
            child: KeepWordsText(
              many > 1 ? '${option.name} ×$many' : option.name,
              style: OrderDetailSampleScreen._sub,
            ),
          ),
        ],
      ),
      prices: [
        if (option.price > 0) ...[
          won(option.price),
          '${line.count}개',
          '+${won(option.price * line.count)}',
        ],
      ],
      style: OrderDetailSampleScreen._sub.copyWith(fontWeight: FontWeight.w500),
    );
  }
}

/// 왼쪽 이름과 오른쪽의 단가 · 수량 · 금액. 이름 칸이 좁아지면 금액을 다음 줄로 내린다.
class _Priced extends StatelessWidget {
  const _Priced({
    required this.name,
    required this.prices,
    required this.style,
  });

  final Widget name;
  final List<String> prices;
  final TextStyle style;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (prices.isEmpty) return name;
      final texts = [for (final p in prices) Text(p, style: style)];
      final scaler = MediaQuery.textScalerOf(context);
      final width = prices.fold(0.0, (sum, p) {
        final text = TextPainter(
          text: TextSpan(text: p, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout();
        final w = text.width;
        text.dispose();
        return sum + _gap + w;
      });
      // 이름에 네 글자 남짓의 자리가 있어야 나란히 놓는다.
      final beside =
          box.maxWidth - width >= scaler.scale(style.fontSize!) * 3.8;
      return MergeSemantics(
        child: beside
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: _gap,
                children: [
                  Expanded(child: name),
                  ...texts,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  name,
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: _gap,
                    children: texts,
                  ),
                ],
              ),
      );
    },
  );
}
