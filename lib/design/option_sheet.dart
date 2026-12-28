import 'package:flutter/material.dart';

import '../navigation/app_nav.dart';
import '../widgets/app_theme.dart';
import '../widgets/keep_words.dart';
import '../widgets/layer_sheet.dart';
import '../widgets/pay_box.dart';
import '../widgets/product_tiles.dart';
import 'option_list.dart';
import 'sample_cart.dart';
import 'sample_options.dart';

/// 옵션변경 시트(Figma 75:2703)를 띄운다. [변경하기]면 바꾼 옵션, 그냥 닫으면 null 이다.
Future<List<SamplePicked>?> changeOptions(SampleCartLine line) =>
    appNav.layerSheet<List<SamplePicked>>(_OptionSheet(line));

class _OptionSheet extends StatefulWidget {
  const _OptionSheet(this.line);

  final SampleCartLine line;

  @override
  State<_OptionSheet> createState() => _OptionSheetState();
}

class _OptionSheetState extends State<_OptionSheet> {
  late final _pick = SamplePick.from(sampleOptionSets, widget.line.options);

  void _change() {
    // 닫히는 동안 다시 눌러도 장바구니가 닫히지 않는다.
    if (ModalRoute.isCurrentOf(context) ?? true) appNav.close(_pick.picked);
  }

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: '옵션변경',
    bottom: Padding(
      padding: const EdgeInsets.only(top: 20),
      // 금액은 한 개의 값이다. 줄 수량은 곱하지 않는다(S-CEOPTC).
      child: AmountButton(
        '변경하기',
        amount: _pick.total(widget.line.price),
        onTap: _pick.ready ? _change : null,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.only(top: 17, bottom: 18),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.soft)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              KeepWordsText(
                widget.line.name,
                style: AppText.popupTitle.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              PriceLine(
                widget.line.price,
                widget.line.original,
                color: AppColors.ink,
                strike: AppColors.sub,
              ),
            ],
          ),
        ),
        OptionList(_pick, onChanged: () => setState(() {})),
      ],
    ),
  );
}
