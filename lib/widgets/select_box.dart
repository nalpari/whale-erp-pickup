import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'motion.dart';

/// 누르면 선택지를 여는 칸(Figma 「Input Box」의 화살표 모양). 높이 52.
class SelectBox extends StatelessWidget {
  const SelectBox(this.text, {super.key, required this.onTap});

  /// 선택한 값이나 안내. 길면 한 줄로 줄인다.
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.soft),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.item,
            ),
          ),
          const AppIcon('down_large', size: 24),
        ],
      ),
    ),
  );
}
