import 'package:flutter/material.dart';

/// 고래 · WHALE · PICKUP ORDER 를 묶은 로고. 기본은 어두운 바탕에 쓰는 밝은색이다.
/// 그림은 Figma 「로고」(3:123, 진한색은 3:313, 가로는 13:1314)에서 받은 원본이다.
class PickupLogo extends StatelessWidget {
  const PickupLogo({super.key})
    : _name = 'pickup_logo',
      _width = 157,
      _height = 166;

  /// 밝은 바탕에 쓰는 진한색. 크기도 작다.
  const PickupLogo.dark({super.key})
    : _name = 'pickup_logo_dark',
      _width = 121,
      _height = 116;

  /// 홈 머리줄에 쓰는 가로 로고. 고래 오른쪽에 글자가 온다.
  const PickupLogo.row({super.key})
    : _name = 'pickup_logo_row',
      _width = 109,
      _height = 46;

  final String _name;
  final double _width;
  final double _height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/$_name.png',
    width: _width,
    height: _height,
    semanticLabel: 'WHALE PICKUP ORDER',
  );
}
