import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'motion.dart';

const _box = 28.0;

/// 체크박스 한 줄(Figma 「Form」).
class CheckOption extends StatelessWidget {
  const CheckOption(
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
        borderRadius: BorderRadius.circular(4),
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
  });

  final String label;
  final T value;
  final T? groupValue;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final on = value == groupValue;
    return _OptionRow(
      label: label,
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
    control: AnimatedContainer(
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
    ),
  );
}

/// 「표시 + 글자」 한 줄. 줄 전체를 누를 수 있고 높이는 44 이상이다.
class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.on,
    this.checked,
    this.toggled,
    this.grouped,
    required this.onTap,
    required this.control,
  });

  final String label;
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
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.check,
                curve: AppMotion.curve,
                style: AppText.item.copyWith(
                  color: on ? AppColors.primary : AppColors.ink,
                ),
                child: Text(label),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
