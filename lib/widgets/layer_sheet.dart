import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'keep_words.dart';

/// 화면 아래에서 올라오는 흰 시트(Figma 2094:2889 · 2094:2976 · 2095:3478). 모양만 있고,
/// 어둠과 함께 띄울 때는 `appNav.layerSheet` 를 쓴다.
class LayerSheet extends StatelessWidget {
  const LayerSheet({
    super.key,
    required this.title,
    this.action,
    required this.child,
    this.bottom,
  });

  final String title;

  /// 제목 오른쪽의 작은 버튼 자리.
  final Widget? action;

  /// 구분선 아래 내용. 길면 이 부분만 스크롤한다.
  final Widget child;

  /// 아래에 고정되는 버튼 자리.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        5,
        24,
        // 시안의 아래 여백 34 에 홈 표시줄 자리가 들어 있다.
        math.max(34, MediaQuery.paddingOf(context).bottom),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 50,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.handle,
                borderRadius: BorderRadius.circular(100),
              ),
            ),
          ),
          // 시안은 글자의 위아래 여백을 뺀 간격이다. 줄 높이와 버튼 칸(44)의 여백,
          // 여백 안에 그려진 구분선(1)만큼 줄인다.
          Container(
            margin: EdgeInsets.only(top: action == null ? 26 : 27),
            padding: EdgeInsets.only(bottom: action == null ? 7 : 4),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.sheetLine)),
            ),
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: KeepWordsText(title, style: AppText.headline),
                  ),
                ),
                ?action,
              ],
            ),
          ),
          Flexible(child: SingleChildScrollView(child: child)),
          ?bottom,
        ],
      ),
    ),
  );
}
