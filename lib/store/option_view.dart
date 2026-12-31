import 'package:flutter/material.dart';

import '../widgets/app_theme.dart';
import '../widgets/count_stepper.dart';
import '../widgets/format.dart';
import 'option_pick.dart';
import 'store_models.dart';

/// 옵션 SET 하나 — 메뉴 상세와 장바구니 옵션변경이 함께 쓴다. 필수선택 표시 — 필수선택 표시, 라디오 · 체크박스, 수량, 「+가격」(MNU-03 ~ 05 · 10).
class OptionSetView extends StatelessWidget {
  const OptionSetView(
    this.pick,
    this.index,
    this.change, {
    super.key,
    required this.last,
  });

  final OptionPick pick;
  final int index;
  final void Function(VoidCallback) change;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final set = pick.sets[index];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.side),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 4),
            child: Row(
              children: [
                Expanded(child: Text(set.name, style: AppText.strong)),
                if (set.isRequired)
                  Text(
                    '필수선택',
                    style: AppText.small.copyWith(color: AppColors.error),
                  ),
              ],
            ),
          ),
          for (final o in set.options) _OptionRow(pick, index, o, change),
          if (!last) const Divider(height: 16, color: AppColors.tabLine),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow(this.pick, this.set, this.option, this.change);

  final OptionPick pick;
  final int set;
  final MenuOption option;
  final void Function(VoidCallback) change;

  @override
  Widget build(BuildContext context) {
    final o = option;
    final multiple = pick.sets[set].isMultiple;
    final qty = pick.qtyOf(set, o);
    final picked = qty > 0;
    final onTap = o.isSoldOut ? null : () => change(() => pick.toggle(set, o));
    final mark = multiple
        ? Checkbox(
            value: picked,
            onChanged: onTap == null ? null : (_) => onTap(),
          )
        // 라디오는 줄 전체가 누르는 곳이라 모양만 그린다.
        : Icon(
            picked ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            color: o.isSoldOut
                ? AppColors.tabOff
                : picked
                ? AppColors.primary
                : AppColors.fieldLine,
          );
    final color = o.isSoldOut
        ? AppColors.tabOff
        : picked
        ? AppColors.primary
        : AppColors.ink;
    return Semantics(
      checked: picked,
      inMutuallyExclusiveGroup: !multiple,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        // 긴 이름 · 큰 글자에서는 줄이 늘어난다.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              // 선택 상태는 줄의 Semantics 가 알린다.
              SizedBox(width: 32, child: ExcludeSemantics(child: mark)),
              const SizedBox(width: 6),
              // 글자가 커서 한 줄에 들어가지 않으면 수량과 금액이 아랫줄로 간다.
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      o.isSoldOut ? '${o.name} · 일시품절' : o.name,
                      style: AppText.body.copyWith(color: color),
                    ),
                    Wrap(
                      spacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (o.maxQuantity != null)
                          // 꺼진 −/+ 를 눌러도 줄 전체 누르기(선택 · 해제)로 넘어가지 않게 막는다.
                          GestureDetector(
                            onTap: () {},
                            excludeFromSemantics: true,
                            behavior: HitTestBehavior.opaque,
                            child: CountStepper.small(
                              label: o.name,
                              count: qty,
                              onMinus: pick.canStep(set, o, -1)
                                  ? () => change(() => pick.step(set, o, -1))
                                  : null,
                              onPlus: pick.canStep(set, o, 1)
                                  ? () => change(() => pick.step(set, o, 1))
                                  : null,
                            ),
                          ),
                        // 0원도 「+0원」(MNU-05).
                        Text(
                          '+${won(o.extraPriceAmount)}',
                          style: AppText.body.copyWith(color: color),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
