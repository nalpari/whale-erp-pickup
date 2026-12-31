import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'keep_words.dart';

/// 목록에 보일 것이 없을 때의 안내(Figma 2103:3990 의 네 가지).
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.circle = AppColors.page,
  });

  /// `assets/icons/` 의 66 크기 아이콘 이름.
  final String icon;
  final String title;

  /// 둘째 줄.
  final String? message;

  /// 글 아래 버튼 자리. 너비는 이 위젯을 놓은 곳을 따른다.
  final Widget? action;

  /// 아이콘 뒤 원의 색.
  final Color circle;

  // 시안은 제목 글자의 위아래 여백을 뺀 간격(22 · 13)이다. 줄 높이의 여백 8 씩 줄인다.
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 120,
        height: 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: circle, shape: BoxShape.circle),
        child: AppIcon(icon, size: 66),
      ),
      const SizedBox(height: 14),
      KeepWordsText(
        title,
        textAlign: TextAlign.center,
        style: AppText.emptyTitle,
      ),
      if (message case final message?) ...[
        const SizedBox(height: 5),
        KeepWordsText(
          message,
          textAlign: TextAlign.center,
          style: AppText.emptyBody,
        ),
      ],
      if (action case final action?) ...[const SizedBox(height: 24), action],
    ],
  );
}
