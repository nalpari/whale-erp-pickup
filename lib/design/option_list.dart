import 'package:flutter/material.dart';

import '../widgets/app_theme.dart';
import '../widgets/count_stepper.dart';
import '../widgets/format.dart';
import '../widgets/keep_words.dart';
import '../widgets/select_options.dart';
import 'sample_options.dart';

/// 옵션 묶음. 메뉴상세와 옵션변경이 같은 모양과 규칙을 쓴다(S-MDOPTN · S-CEOPTC).
class OptionList extends StatelessWidget {
  const OptionList(this.pick, {super.key, required this.onChanged});

  final SamplePick pick;

  /// [pick] 이 바뀐 뒤에 부른다.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final (i, set) in pick.sets.indexed) _set(i, set)],
  );

  Widget _set(int at, SampleOptionSet set) => Container(
    padding: const EdgeInsets.only(top: 14, bottom: 11),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.soft)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: KeepWordsText(
                  set.name,
                  style: AppText.itemName.copyWith(
                    fontSize: 16,
                    letterSpacing: -0.4,
                    color: AppColors.dark,
                  ),
                ),
              ),
              if (set.required)
                Text(
                  '필수선택',
                  style: AppText.item.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColors.alert,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        for (final (i, option) in set.options.indexed)
          _option(at, i, set, option),
      ],
    ),
  );

  Widget _option(int set, int at, SampleOptionSet of, SampleOption option) {
    final count = pick.countOf(set, at);
    final amount = '+${won(option.price)}';
    void toggle() {
      pick.toggle(set, at);
      onChanged();
    }

    if (!of.many) {
      return RadioOption(
        option.name,
        value: at,
        groupValue: count > 0 ? at : null,
        onChanged: (_) => toggle(),
        amount: amount,
      );
    }
    final max = option.max;
    if (max == null) {
      return CheckOption(
        option.name,
        value: count > 0,
        onChanged: (_) => toggle(),
        amount: amount,
      );
    }
    void step(int by) {
      pick.setCount(set, at, count + by);
      onChanged();
    }

    // 글자가 커서 한 줄에 들어가지 않으면 수량과 금액이 아랫줄로 간다.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        CheckOption(option.name, value: count > 0, onChanged: (_) => toggle()),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            CountStepper.small(
              count: count,
              label: option.name,
              onMinus: count > 0 ? () => step(-1) : null,
              onPlus: count < max ? () => step(1) : null,
            ),
            Text(
              amount,
              style: AppText.itemSub.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.dark,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
