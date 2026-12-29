import 'dart:math' show max, min;

import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/format.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/top_nav.dart';
import '../cart_parts.dart';
import '../sample_cart.dart';
import '../sample_order.dart';
import '../store_parts.dart';

/// 주문상세의 [영수증 보기]. 풀팝업이라 아래에서 올라오고 X 와 뒤로가기로 닫는다(NAV-17).
void openReceipt(SampleOrder order) => appNav.push<void>(
  AppScreen.addressSearch,
  args: BackScope(
    screen: AppScreen.addressSearch,
    child: ReceiptSampleScreen(order: order),
  ),
);

/// 전자영수증 풀팝업(옛 디자인 ktJA5d0a4XhaUad5nyeMaK 596:27030 은 구성만). 내용과 줄을 숨기는
/// 규칙은 명세(S-ERVIEW)를 따른다. 저장은 하지 않고 안내만 보인다.
class ReceiptSampleScreen extends StatelessWidget {
  const ReceiptSampleScreen({super.key, this._order});

  final SampleOrder? _order;
  SampleOrder get order => _order ?? sampleDetail;

  static final _pay = AppText.nameLarge.copyWith(color: AppColors.pay);
  static const _pad = EdgeInsets.symmetric(
    horizontal: AppSpace.edge,
    vertical: 20,
  );

  @override
  Widget build(BuildContext context) {
    final cancel = order.cancel;
    final seller = order.seller;
    final easy = order.method != PayMethod.card;
    return SampleFrame(
      header: TopNav(title: '전자 영수증', center: true, onClose: appNav.back),
      nav: SampleBottomBar(
        AppButton.look(
          '전자 영수증 다운로드',
          ButtonLook.dark,
          asset: 'download',
          onTap: () => appNav.toast('영수증이 저장되었습니다.'),
        ),
      ),
      sections: [
        if (cancel != null)
          _info([
            Semantics(
              header: true,
              child: const KeepWordsText('주문취소', style: AppText.headline),
            ),
            // 환불이 끝나야 보인다. 모든 환불은 전액이다(ORD-10).
            if (cancel.refundedAt case final at?) ...[
              _Labeled('취소 금액', won(order.paid)),
              _Labeled('취소 일시', stamp(at)),
            ],
          ]),
        _info([
          _Labeled('점포명', order.store),
          _Labeled('전화번호', seller.phone),
          _Labeled('주소', seller.address),
          _Labeled('대표자', seller.owner),
          _Labeled('사업자 번호', seller.businessNumber),
          _Labeled('판매 일자', stamp(order.paidAt)),
          _Labeled('주문번호', order.no),
        ]),
        CartSection(
          line: true,
          padding: EdgeInsets.zero,
          children: [
            _Menus(order.lines),
            Padding(
              padding: _pad,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: _amounts(),
              ),
            ),
          ],
        ),
        _info([
          _Amount(
            KeepWordsText(
              easy ? order.method.label : '카드 결제',
              style: AppText.itemName,
            ),
            won(order.paid),
            style: AppText.itemName,
          ),
          if (!easy) ...const [
            _Labeled('카드 번호', '1234-12**-****-****'),
            _Labeled('거래 종류', '신용구매'),
            _Labeled('거래 구분', '일시불'),
          ],
          const _Labeled('승인 번호', '12345678'),
          _Labeled('승인 일시', stamp(order.paidAt)),
          if (!easy) const _Labeled('매입사명', '행복카드'),
        ]),
      ],
    );
  }

  static Widget _info(List<Widget> rows) => CartSection(
    line: true,
    padding: _pad,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: rows,
      ),
    ],
  );

  List<Widget> _amounts() {
    final tax = order.tax;
    return [
      _Amount(
        KeepWordsText('주문 금액', style: AppText.itemName),
        won(order.amount),
        style: AppText.itemName,
      ),
      if (order.discount > 0)
        _Amount(
          KeepWordsText('할인 금액', style: AppText.item),
          '-${won(order.discount)}',
          style: AppText.itemName,
        ),
      _Amount(
        KeepWordsText('결제 금액', style: _pay),
        won(order.paid),
        style: _pay,
      ),
      // 면세 메뉴만 있으면 구분을 보이지 않는다.
      if (tax.supply > 0) ...[
        _tax('과세 금액', tax.supply),
        _tax('부가세', tax.vat),
        if (tax.free > 0) _tax('면세 금액', tax.free),
      ],
    ];
  }

  static Widget _tax(String name, int amount) => _Amount(
    BulletText(name),
    won(amount),
    style: BulletText.style.copyWith(fontWeight: FontWeight.w500),
  );
}

/// 왼쪽 이름과 오른쪽 끝의 금액. 글자를 크게 써서 금액이 너무 넓으면 이름의 자리를 남기고 줄인다.
class _Amount extends StatelessWidget {
  const _Amount(this.name, this.text, {required this.style});

  final Widget name;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Expanded(child: name),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth * 0.7),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(text, style: style),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 이름과 값 한 줄. 이름 칸의 너비가 모두 같아 값이 두 줄이 되어도 값의 자리에 맞는다.
class _Labeled extends StatelessWidget {
  const _Labeled(this.name, this.value);

  final String name;
  final String value;

  /// 가장 긴 이름. 이 너비로 이름 칸을 정한다.
  static const _longest = '사업자 번호';

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          SizedBox(
            width: min(
              lineWidth(context, _longest, BulletText.style),
              box.maxWidth * 0.4,
            ),
            child: KeepWordsText(name, style: BulletText.style),
          ),
          const ExcludeSemantics(child: Text(':', style: AppText.item)),
          Expanded(child: KeepWordsText(value, style: AppText.item)),
        ],
      ),
    ),
  );
}

/// 메뉴 · 단가 · 수량 · 금액 표. 머리글과 모든 줄이 같은 칸 너비를 쓴다.
/// 이름 칸이 좁아지면 숫자 세 칸을 이름 아랫줄에 놓는다.
class _Menus extends StatelessWidget {
  const _Menus(this.lines);

  final List<SampleCartLine> lines;

  static const _gap = 14.0;
  static const _aligns = [
    Alignment.centerRight,
    Alignment.center,
    Alignment.centerRight,
  ];
  static final _head = AppText.itemSub.copyWith(fontWeight: FontWeight.w500);
  static final _optionTotal = BulletText.style.copyWith(
    fontWeight: FontWeight.w500,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final head = _cells(const ['단가', '수량', '금액'], [_head, _head, _head]);
      final menus = [
        for (final line in lines)
          (
            name: line.name,
            cells: _cells(linePrices(line), const [
              AppText.item,
              AppText.item,
              AppText.itemName,
            ]),
            options: [
              for (final o in line.options)
                (
                  name: pickedLabel(o),
                  cells: _cells(pickedPrices(o, line.count), [
                    BulletText.style,
                    BulletText.style,
                    _optionTotal,
                  ]),
                ),
            ],
          ),
      ];
      final widths = [0.0, 0.0, 0.0];
      for (final cells in [
        head,
        for (final m in menus) ...[m.cells, for (final o in m.options) o.cells],
      ]) {
        for (final (i, c) in cells.indexed) {
          widths[i] = max(
            widths[i],
            lineWidth(context, c.data!, c.style!).ceilToDouble(),
          );
        }
      }
      final room = box.maxWidth - AppSpace.edge * 2;
      final numbers = widths.reduce((a, b) => a + b);
      final beside =
          room - numbers - _gap * 3 >=
          MediaQuery.textScalerOf(context).scale(15) * 3.8;
      // 글자를 크게 써서 숫자만으로도 넘치면 세 칸을 같은 비율로 줄인다.
      final fit = min(1.0, (room - _gap * 2) / numbers);

      Widget row(Widget name, List<Text> cells) {
        if (cells.isEmpty) return name;
        final values = Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: _gap,
          children: [
            for (final (i, c) in cells.indexed)
              SizedBox(
                width: widths[i] * fit,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: _aligns[i],
                  child: c,
                ),
              ),
          ],
        );
        return MergeSemantics(
          child: beside
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: _gap,
                  children: [
                    Expanded(child: name),
                    values,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    name,
                    Align(alignment: Alignment.centerRight, child: values),
                  ],
                ),
        );
      }

      Widget block(double top, double bottom, List<Widget> children) =>
          Container(
            padding: EdgeInsets.fromLTRB(
              AppSpace.edge,
              top,
              AppSpace.edge,
              bottom,
            ),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.tabLine)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: children,
            ),
          );

      return Column(
        children: [
          block(16, 11, [row(Text('메뉴', style: _head), head)]),
          for (final m in menus)
            block(17, 17, [
              row(KeepWordsText(m.name, style: AppText.itemName), m.cells),
              for (final o in m.options) row(BulletText(o.name), o.cells),
            ]),
        ],
      );
    },
  );

  static List<Text> _cells(List<String> texts, List<TextStyle> styles) => [
    for (final (i, t) in texts.indexed) Text(t, style: styles[i], maxLines: 1),
  ];
}
