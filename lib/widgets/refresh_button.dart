import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'motion.dart';

/// 새로고침(Figma 44:2311). 보이는 크기는 24, 누르는 칸은 44 다. 누를 때마다 한 바퀴 돈다.
class RefreshButton extends StatefulWidget {
  const RefreshButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  State<RefreshButton> createState() => _RefreshButtonState();
}

class _RefreshButtonState extends State<RefreshButton> {
  /// 도는 중에 또 눌러도 보이던 데서 이어서 돈다.
  int _turns = 0;

  void _tap() {
    if (!AppMotion.still(context)) setState(() => _turns++);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: _tap,
    label: '새로고침',
    scale: 0.9,
    child: SizedBox.square(
      dimension: 44,
      child: Center(
        child: AnimatedRotation(
          turns: _turns.toDouble(),
          duration: AppMotion.spin,
          curve: AppMotion.curve,
          child: const AppIcon('refresh', size: 24),
        ),
      ),
    ),
  );
}
