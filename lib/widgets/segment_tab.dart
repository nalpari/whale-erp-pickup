import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'keep_words.dart';
import 'motion.dart';

/// 나란한 탭(Figma 「Tab」). 보라색 바탕이 선택한 칸으로 미끄러진다.
class SegmentTab extends StatelessWidget {
  const SegmentTab({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  static const _gap = 6.0;

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: AppColors.segment,
      borderRadius: BorderRadius.circular(12),
    ),
    child: LayoutBuilder(
      builder: (context, box) {
        final width =
            ((box.maxWidth - _gap * (labels.length - 1)) / labels.length)
                .floorToDouble();
        return Stack(
          children: [
            AnimatedPositioned(
              duration: AppMotion.move(context, AppMotion.tab),
              curve: AppMotion.curve,
              left: index * (width + _gap),
              top: 0,
              bottom: 0,
              width: width,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Row(
              spacing: _gap,
              children: [
                for (final (i, label) in labels.indexed)
                  SizedBox(
                    width: width,
                    child: Tappable(
                      onTap: () => onChanged(i),
                      selected: i == index,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 52),
                        padding: const EdgeInsets.all(4),
                        alignment: Alignment.center,
                        child: AnimatedDefaultTextStyle(
                          duration: AppMotion.tab,
                          curve: AppMotion.curve,
                          textAlign: TextAlign.center,
                          style: AppText.item.copyWith(
                            fontWeight: i == index
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: i == index ? Colors.white : AppColors.hint,
                          ),
                          child: KeepWordsText(label),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}
