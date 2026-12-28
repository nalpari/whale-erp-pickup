import 'dart:math' show max;

import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'motion.dart';

/// 「− 수량 +」(MNU-07). 누를 수 없는 쪽은 null 을 넘긴다.
class CountStepper extends StatelessWidget {
  const CountStepper({
    super.key,
    required this.count,
    required this.onMinus,
    required this.onPlus,
    this.compact = false,
    this.label = '수량',
  }) : filled = false,
       small = false;

  /// 기본 컴포넌트 시안의 모양(Figma 「Num Add」). 숫자가 위아래로 짧게 바뀐다.
  const CountStepper.filled({
    super.key,
    required this.count,
    required this.onMinus,
    required this.onPlus,
    this.label = '수량',
  }) : compact = false,
       small = false,
       filled = true;

  /// 옵션 줄 안의 작은 모양(Figma 「Num」). 보이는 높이는 28 이고 누르는 칸은 44 다.
  const CountStepper.small({
    super.key,
    required this.count,
    required this.onMinus,
    required this.onPlus,
    this.label = '수량',
  }) : compact = false,
       small = true,
       filled = true;

  final int count;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  /// 옵션 줄 안의 작은 모양.
  final bool compact;
  final bool filled;
  final bool small;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (small) return _Small(this);
    if (filled) return _buildFilled();
    final size = compact ? 32.0 : 44.0;
    Widget button(IconData icon, VoidCallback? onTap, String tip) => SizedBox(
      width: size,
      height: size,
      child: IconButton(
        onPressed: onTap,
        tooltip: '$label $tip',
        padding: EdgeInsets.zero,
        iconSize: compact ? 16 : 20,
        color: AppColors.ink,
        disabledColor: AppColors.tabOff,
        icon: Icon(icon),
      ),
    );
    final number = Text(
      '$count',
      textAlign: TextAlign.center,
      style: AppText.body,
      semanticsLabel: '$label $count',
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.fieldLine),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          button(Icons.remove, onMinus, '빼기'),
          if (compact)
            SizedBox(width: 28, child: number)
          else
            Expanded(child: number),
          button(Icons.add, onPlus, '더하기'),
        ],
      ),
    );
  }

  Widget _buildFilled() {
    Widget button(String icon, VoidCallback? onTap, String tip, bool left) {
      const line = BorderSide(color: AppColors.stepLine);
      const round = Radius.circular(7);
      return Tappable(
        onTap: onTap,
        label: '$label $tip',
        scale: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.page,
            borderRadius: BorderRadius.horizontal(
              left: left ? round : Radius.zero,
              right: left ? Radius.zero : round,
            ),
          ),
          child: Container(
            width: 48,
            decoration: BoxDecoration(
              border: left
                  ? const Border(right: line)
                  : const Border(left: line),
            ),
            alignment: Alignment.center,
            child: PressScale(
              enabled: onTap != null,
              scale: 0.9,
              child: SizedBox.square(
                dimension: 44,
                child: Center(
                  child: AppIcon(
                    icon,
                    size: left ? 24 : 14,
                    color: onTap == null ? AppColors.stepOff : AppColors.dark,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.soft),
        borderRadius: BorderRadius.circular(8),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            button('minus', onMinus, '빼기', true),
            Expanded(
              child: Semantics(
                container: true,
                label: '$label $count',
                excludeSemantics: true,
                child: Center(child: _SlidingCount(count)),
              ),
            ),
            button('plus', onPlus, '더하기', false),
          ],
        ),
      ),
    );
  }
}

class _Small extends StatelessWidget {
  const _Small(this.of);

  static const _cell = 28.0;

  final CountStepper of;

  @override
  Widget build(BuildContext context) {
    final height = max(
      _cell,
      MediaQuery.textScalerOf(context).scale(15) * 1.5 + 2,
    );
    const line = BorderSide(color: AppColors.stepLine);
    const round = Radius.circular(6);

    /// 칸은 28 이지만 숫자 쪽으로 16 더 눌린다.
    Widget button(String icon, VoidCallback? onTap, String tip, bool left) =>
        Tappable(
          onTap: onTap,
          label: '${of.label} $tip',
          scale: 0.9,
          child: SizedBox(
            width: 44,
            child: Align(
              alignment: left ? Alignment.centerLeft : Alignment.centerRight,
              child: SizedBox(
                width: _cell,
                child: Center(
                  child: AppIcon(
                    icon,
                    size: left ? 24 : 10,
                    color: onTap == null ? AppColors.stepOff : AppColors.dark,
                  ),
                ),
              ),
            ),
          ),
        );

    Widget cell(bool left) => Container(
      width: _cell,
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.horizontal(
          left: left ? round : Radius.zero,
          right: left ? Radius.zero : round,
        ),
      ),
      foregroundDecoration: BoxDecoration(
        border: left ? const Border(right: line) : const Border(left: line),
      ),
    );

    return SizedBox(
      height: max(44, height),
      child: Stack(
        children: [
          Center(
            widthFactor: 1,
            child: Container(
              height: height,
              foregroundDecoration: BoxDecoration(
                // 시안처럼 선이 칸 밖에 있어 크기에 들지 않는다.
                border: Border.all(
                  color: AppColors.soft,
                  strokeAlign: BorderSide.strokeAlignOutside,
                ),
                borderRadius: const BorderRadius.all(round),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cell(true),
                  Semantics(
                    container: true,
                    label: '${of.label} ${of.count}',
                    excludeSemantics: true,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 47),
                      child: Center(
                        widthFactor: 1,
                        child: _SlidingCount(of.count),
                      ),
                    ),
                  ),
                  cell(false),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: button('minus_small', of.onMinus, '빼기', true),
          ),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: button('plus_small', of.onPlus, '더하기', false),
          ),
        ],
      ),
    );
  }
}

/// 늘면 위로, 줄면 아래로 짧게 바뀌는 숫자. 보이는 값을 이어서 움직여 연달아 눌러도 끊기지 않는다.
class _SlidingCount extends StatelessWidget {
  const _SlidingCount(this.count);

  static const _slide = 10.0;

  final int count;

  @override
  Widget build(BuildContext context) {
    final style = AppText.item.copyWith(color: AppColors.sub);
    if (AppMotion.still(context)) return Text('$count', style: style);
    Widget number(int n, double shift) => Opacity(
      opacity: 1 - shift.abs(),
      child: Transform.translate(
        offset: Offset(0, shift * _slide),
        child: Text('$n', style: style),
      ),
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(end: count.toDouble()),
      duration: AppMotion.number,
      curve: AppMotion.curve,
      builder: (_, value, _) {
        final low = value.floor();
        final part = value - low;
        return Stack(
          alignment: Alignment.center,
          children: [
            number(low, -part),
            if (part > 0) number(low + 1, 1 - part),
          ],
        );
      },
    );
  }
}
