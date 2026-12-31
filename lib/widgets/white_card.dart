import 'package:flutter/material.dart';

import 'app_theme.dart';

/// 입력칸이나 글자 여러 줄을 묶는 흰 카드(가입 시안의 「Row」).
class WhiteCard extends StatelessWidget {
  const WhiteCard({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 32),
    required this.children,
  });

  /// 테두리(1) 안쪽 여백. 마지막 줄이 보이는 것보다 큰 누르는 칸이면 아래를 그만큼 줄인다.
  final EdgeInsets padding;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.cardEdge),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}
