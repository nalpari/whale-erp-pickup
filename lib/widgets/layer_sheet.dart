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
    this.scrollAll = false,
  });

  final String title;

  /// 제목 오른쪽의 작은 버튼 자리.
  final Widget? action;

  /// 구분선 아래 내용. 길면 이 부분만 스크롤한다.
  final Widget child;

  /// 아래에 고정되는 버튼 자리.
  final Widget? bottom;

  /// 제목과 버튼까지 함께 스크롤한다. 글자가 커서 고정된 부분만으로 화면을 넘길 때 쓴다.
  final bool scrollAll;

  @override
  Widget build(BuildContext context) => SheetBase(
    children: scrollAll
        ? [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [_head(), child, ?bottom],
                ),
              ),
            ),
          ]
        : [
            _head(),
            Flexible(child: SingleChildScrollView(child: child)),
            ?bottom,
          ],
  );

  Widget _head() =>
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
      );
}

/// 제목이 없는 시트의 바탕. 위 모서리가 둥글고 손잡이가 있다. 키보드가 올라오면 내용이 그 위로 간다.
class SheetBase extends StatelessWidget {
  const SheetBase({
    super.key,
    this.side = AppSpace.layer,
    this.bottom,
    required this.children,
  });

  /// 좌우 여백.
  final double side;

  /// 아래 여백. 없으면 34 와 홈 표시줄 자리 중 큰 쪽이다.
  final double? bottom;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // 시안의 아래 여백 34 에 홈 표시줄 자리가 들어 있다.
    final space = bottom ?? math.max(34, MediaQuery.paddingOf(context).bottom);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          side,
          5,
          side,
          // 키보드가 움직이는 동안 끊기지 않게 둘 중 큰 쪽을 쓴다.
          math.max(space, keyboard > 0 ? keyboard + 16 : 0),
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
            ...children,
          ],
        ),
      ),
    );
  }
}
