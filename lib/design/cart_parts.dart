import 'package:flutter/material.dart';

import '../widgets/app_theme.dart';
import '../widgets/keep_words.dart';

/// 장바구니의 흰 묶음. 제목 아래에 화면 너비의 선이 있다.
class CartSection extends StatelessWidget {
  const CartSection({
    super.key,
    this.title,
    this.star = false,
    this.trailing,
    this.line = false,
    required this.padding,
    required this.children,
  });

  final String? title;

  /// 제목 뒤의 필수 표시.
  final bool star;

  /// 제목 오른쪽 글자.
  final String? trailing;

  /// 아래 선.
  final bool line;
  final EdgeInsets padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border(
        top: const BorderSide(color: AppColors.tabLine),
        bottom: line
            ? const BorderSide(color: AppColors.tabLine)
            : BorderSide.none,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?)
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.edge,
              // 위의 선(1)을 더해 묶음의 위 여백 22 가 된다.
              21,
              AppSpace.edge,
              9,
            ),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.soft)),
            ),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: KeepWordsText.rich(
                      TextSpan(
                        text: title,
                        children: [
                          if (star)
                            const TextSpan(
                              text: ' *',
                              semanticsLabel: ' 필수',
                              style: TextStyle(color: AppColors.alert),
                            ),
                        ],
                      ),
                      style: AppText.headline,
                    ),
                  ),
                ),
                if (trailing case final trailing?)
                  Text(
                    trailing,
                    style: AppText.item.copyWith(color: AppColors.sub),
                  ),
              ],
            ),
          ),
        Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    ),
  );
}

/// 묶음 안의 작은 제목.
class CartLabel extends StatelessWidget {
  const CartLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: KeepWordsText(text, style: AppText.subTitle),
  );
}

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
