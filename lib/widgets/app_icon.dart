import 'package:flutter/material.dart';

import 'motion.dart';

/// Figma 원본 아이콘(`assets/icons/`). [color] 가 바뀌면 부드럽게 바뀐다.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.name, {
    super.key,
    required this.size,
    required this.color,
  });

  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<Color?>(
    tween: ColorTween(end: color),
    duration: AppMotion.menu,
    curve: AppMotion.curve,
    builder: (_, c, _) => Image.asset(
      'assets/icons/$name.png',
      width: size,
      height: size,
      color: c,
      excludeFromSemantics: true,
    ),
  );
}
