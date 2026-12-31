import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'keep_words.dart';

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
