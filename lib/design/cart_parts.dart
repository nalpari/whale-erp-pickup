import 'package:flutter/material.dart';

import '../widgets/app_theme.dart';
import '../widgets/keep_words.dart';

export '../widgets/cart_section.dart';

/// [text] 를 한 줄로 그린 너비.
double lineWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// 회색 점이 앞에 있는 글. 옵션 이름과 세금 구분에 쓴다.
class BulletText extends StatelessWidget {
  const BulletText(this.text, {super.key});

  final String text;

  static final style = AppText.item.copyWith(color: AppColors.sub);

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Container(
        width: 4,
        height: 4,
        margin: const EdgeInsets.only(top: 10),
        decoration: const BoxDecoration(
          color: AppColors.stepOff,
          shape: BoxShape.circle,
        ),
      ),
      Flexible(child: KeepWordsText(text, style: style)),
    ],
  );
}

/// 양쪽 끝에 놓는 이름과 값.
class CartPair extends StatelessWidget {
  const CartPair(
    this.name,
    this.text, {
    super.key,
    required this.style,
    required this.value,
  });

  final String name;
  final String text;
  final TextStyle style;
  final TextStyle value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      spacing: 12,
      children: [
        Expanded(child: KeepWordsText(name, style: style)),
        Text(text, style: value),
      ],
    ),
  );
}
