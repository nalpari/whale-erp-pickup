import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'motion.dart';

/// 화면 맨 아래 정보(Figma 「Footer」). 링크마다 누르는 칸 높이가 44 다.
class AppFooter extends StatelessWidget {
  const AppFooter({super.key, required this.links});

  final List<(String, VoidCallback)> links;

  static const _style = TextStyle(
    fontSize: 13,
    height: 1.5,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.325,
    color: AppColors.footer,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 32, bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text.rich(
          TextSpan(
            style: TextStyle(color: AppColors.footerStrong),
            children: [
              TextSpan(
                text: 'WHALE',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: ' PICKUP ORDER'),
            ],
          ),
          style: _style,
        ),
        Wrap(
          children: [
            for (final (i, (label, onTap)) in links.indexed)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Tappable(
                      onTap: onTap,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(label, style: _style),
                        ),
                      ),
                    ),
                  ),
                  if (i < links.length - 1)
                    Container(
                      width: 1,
                      height: 9,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      color: AppColors.footerLine,
                    ),
                ],
              ),
          ],
        ),
        const Text('Copyright © WHALE. All rights reserved.', style: _style),
      ],
    ),
  );
}
