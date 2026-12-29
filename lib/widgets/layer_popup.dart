import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'buttons.dart';
import 'keep_words.dart';

/// 화면 가운데에 뜨는 흰 팝업(Figma 2109:4496). 모양만 있고, 어둠과 함께 띄울 때는 `appNav.popup` 을 쓴다.
class LayerPopup extends StatelessWidget {
  const LayerPopup({
    super.key,
    required this.title,
    this.body,
    this.ok = '확인',
    required this.onOk,
    this.cancel,
    this.onCancel,
    this.namesRoute = false,
  });

  /// [body] 에서 굵게 보일 글자.
  static const strong = TextStyle(fontWeight: FontWeight.w600);

  final String title;

  /// 본문. 굵은 글자는 [strong] 을 넣은 TextSpan 으로 나눈다.
  final InlineSpan? body;
  final String ok;
  final VoidCallback onOk;

  /// 왼쪽 버튼. 없으면 [ok] 하나만 넓게 보인다.
  final String? cancel;
  final VoidCallback? onCancel;

  /// 창으로 띄울 때 제목을 화면 이름으로 읽게 한다(`appNav.popup`).
  final bool namesRoute;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 275),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(32),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        // 시안은 글자의 위아래 여백을 뺀 간격이다. 줄 높이의 여백만큼 줄인다.
        padding: const EdgeInsets.fromLTRB(
          AppSpace.layer,
          25,
          AppSpace.layer,
          32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 글이 길면 글만 스크롤하고 버튼은 늘 보인다.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      namesRoute: namesRoute ? true : null,
                      child: KeepWordsText(title, style: AppText.popupTitle),
                    ),
                    if (body case final body?) ...[
                      const SizedBox(height: 6),
                      KeepWordsText.rich(body, style: AppText.popupBody),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 27),
            Row(
              spacing: AppSpace.buttons,
              children: [
                if (cancel case final cancel?)
                  Expanded(
                    child: AppButton.look(
                      cancel,
                      ButtonLook.line,
                      onTap: onCancel,
                    ),
                  ),
                Expanded(
                  child: AppButton.look(ok, ButtonLook.active, onTap: onOk),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
