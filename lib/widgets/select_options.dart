import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'keep_words.dart';
import 'motion.dart';

const _box = 28.0;

/// 체크박스 한 줄(Figma 「Form」). 약관이면 [required] 와 [onView] 를 넣는다.
class CheckOption extends StatelessWidget {
  const CheckOption(
    this.label, {
    super.key,
    required this.value,
    required this.onChanged,
    this.required,
    this.strong = false,
    this.round = false,
    this.onView,
    this.amount,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// 글자 앞에 붙는 「필수」(true) · 「선택」(false). null 이면 붙이지 않는다.
  final bool? required;

  /// 「전체 동의」처럼 굵은 글자.
  final bool strong;

  /// 둥근 체크와 흐린 글자(회원탈퇴의 유의사항 확인, Figma 46:3375).
  final bool round;

  /// 있으면 줄 오른쪽 끝에 「보기」를 표시한다. 체크와 따로 눌린다.
  final VoidCallback? onView;

  /// 있으면 줄 오른쪽 끝에 보이는 금액(「+500원」). 켜져도 색이 그대로다.
  final String? amount;

  @override
  Widget build(BuildContext context) {
    final row = _row();
    if (onView == null) return row;
    return Row(
      children: [
        Expanded(child: row),
        Tappable(
          onTap: onView,
          label: '$label 보기',
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Align(
              alignment: Alignment.centerRight,
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                '보기',
                style: AppText.itemSub.copyWith(color: AppColors.view),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _row() => _OptionRow(
    label: label,
    required: required,
    style: strong
        ? AppText.itemName.copyWith(color: AppColors.sub)
        : round
        ? AppText.item.copyWith(color: AppColors.hint)
        : AppText.item,
    amount: amount,
    on: value,
    checked: value,
    onTap: onChanged == null ? null : () => onChanged!(!value),
    control: AnimatedContainer(
      duration: AppMotion.check,
      curve: AppMotion.curve,
      width: _box,
      height: _box,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: value ? AppColors.primary : Colors.white,
        border: Border.all(color: value ? AppColors.primary : AppColors.soft),
        borderRadius: BorderRadius.circular(round ? _box / 2 : 4),
      ),
      child: FadeMark(
        visible: value,
        child: const AppIcon('check', size: 12, color: Colors.white),
      ),
    ),
  );
}

/// 라디오 한 줄. [value] 가 [groupValue] 와 같으면 켜진 모양이다.
class RadioOption<T> extends StatelessWidget {
  const RadioOption(
    this.label, {
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.amount,
  });

  final String label;
  final T value;
  final T? groupValue;
  final ValueChanged<T>? onChanged;

  /// 있으면 줄 오른쪽 끝에 보이는 금액(「+300원」). 글자와 함께 켜진 색이 된다.
  final String? amount;

  @override
  Widget build(BuildContext context) {
    final on = value == groupValue;
    return _OptionRow(
      label: label,
      amount: amount,
      amountTints: true,
      on: on,
      checked: on,
      grouped: true,
      onTap: onChanged == null ? null : () => onChanged!(value),
      control: AnimatedContainer(
        duration: AppMotion.check,
        curve: AppMotion.curve,
        width: _box,
        height: _box,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: on ? AppColors.primary : AppColors.soft),
        ),
        child: FadeMark(
          visible: on,
          child: const SizedBox.square(
            dimension: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 켜고 끄는 스위치 한 줄. 손잡이가 옆으로 미끄러진다.
class ToggleOption extends StatelessWidget {
  const ToggleOption(
    this.label, {
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => _OptionRow(
    label: label,
    on: value,
    toggled: value,
    onTap: onChanged == null ? null : () => onChanged!(!value),
    control: _Switch(value),
  );
}

/// 설정 한 줄(환경설정, Figma 46:3566). 이름은 왼쪽, 스위치는 오른쪽 끝에 있고 줄 전체가 눌린다.
class SettingRow extends StatelessWidget {
  const SettingRow(
    this.name, {
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String name;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    enabled: true,
    toggled: value,
    onTap: () => onChanged(!value),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: () => onChanged(!value),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: KeepWordsText(
                name,
                style: AppText.itemName.copyWith(
                  fontSize: 16,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            _Switch(value),
          ],
        ),
      ),
    ),
  );
}

/// 스위치 모양. 누르는 동작은 줄이 처리한다.
class _Switch extends StatelessWidget {
  const _Switch(this.value);

  final bool value;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.toggle,
    curve: AppMotion.curve,
    width: 48,
    height: _box,
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: value ? AppColors.primary : AppColors.soft,
      borderRadius: BorderRadius.circular(_box / 2),
    ),
    child: AnimatedAlign(
      alignment: value ? Alignment.centerRight : Alignment.centerLeft,
      duration: AppMotion.move(context, AppMotion.toggle),
      curve: AppMotion.curve,
      child: const SizedBox.square(
        dimension: 22,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    ),
  );
}

/// 「표시 + 글자」 한 줄. 줄 전체를 누를 수 있고 높이는 44 이상이다.
class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    this.required,
    this.style = AppText.item,
    this.amount,
    this.amountTints = false,
    required this.on,
    this.checked,
    this.toggled,
    this.grouped,
    required this.onTap,
    required this.control,
  });

  final String label;
  final bool? required;
  final TextStyle style;
  final String? amount;

  /// 켜지면 금액도 색이 바뀌는지.
  final bool amountTints;
  final bool on;
  final bool? checked;
  final bool? toggled;
  final bool? grouped;
  final VoidCallback? onTap;
  final Widget control;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    enabled: onTap != null,
    checked: checked,
    toggled: toggled,
    inMutuallyExclusiveGroup: grouped,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            control,
            const SizedBox(width: 8),
            Flexible(
              fit: amount == null ? FlexFit.loose : FlexFit.tight,
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.check,
                curve: AppMotion.curve,
                style: on ? style.copyWith(color: AppColors.primary) : style,
                child: required == null
                    ? KeepWordsText(label)
                    : KeepWordsText.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: required! ? '필수' : '선택',
                              style: TextStyle(
                                color: required!
                                    ? AppColors.alert
                                    : AppColors.hint,
                              ),
                            ),
                            TextSpan(text: '  $label'),
                          ],
                        ),
                      ),
              ),
            ),
            if (amount != null) ...[
              const SizedBox(width: 8),
              AnimatedDefaultTextStyle(
                duration: AppMotion.check,
                curve: AppMotion.curve,
                style: AppText.itemSub.copyWith(
                  fontWeight: FontWeight.w500,
                  color: on && amountTints ? AppColors.primary : AppColors.ink,
                ),
                child: Text(amount!),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
