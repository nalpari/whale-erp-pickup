import 'package:flutter/material.dart';

/// 고래 · WHALE · PICKUP ORDER 를 묶은 밝은색 로고. 어두운 바탕에 쓴다.
/// 그림은 Figma 「로고」(3:123)에서 받은 원본이다.
class PickupLogo extends StatelessWidget {
  const PickupLogo({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/pickup_logo.png',
    width: 157,
    height: 166,
    semanticLabel: 'WHALE PICKUP ORDER',
  );
}
