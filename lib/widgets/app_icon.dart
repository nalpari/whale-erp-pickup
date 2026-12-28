import 'package:flutter/material.dart';

import 'motion.dart';

/// Figma 원본 아이콘(`assets/icons/`). [color] 가 바뀌면 부드럽게 바뀐다.
/// [color] 가 없으면 원본 색 그대로 보인다(안쪽이 흰 큰 아이콘).
class AppIcon extends StatelessWidget {
  const AppIcon(this.name, {super.key, required this.size, this.color});

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => color == null
      ? _image(null)
      : TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: color),
          duration: AppMotion.menu,
          curve: AppMotion.curve,
          builder: (_, c, _) => _image(c),
        );

  Widget _image(Color? color) => Image.asset(
    'assets/icons/$name.png',
    width: size,
    height: size,
    color: color,
    excludeFromSemantics: true,
  );
}
