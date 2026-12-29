import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'keep_words.dart';
import 'motion.dart';

/// 입력칸 · 묶음의 이름. [required] 면 붉은 * 를 붙이고 낭독기는 「필수」라고 읽는다.
class InputTitle extends StatelessWidget {
  const InputTitle(
    this.text, {
    super.key,
    this.required = false,
    this.large = false,
  });

  final String text;
  final bool required;

  /// 바텀시트의 칸 이름. 글자가 15 이고 * 도 굵다.
  final bool large;

  @override
  Widget build(BuildContext context) => KeepWordsText.rich(
    TextSpan(
      text: text,
      children: [
        if (required)
          TextSpan(
            text: ' *',
            style: TextStyle(
              fontWeight: large ? null : FontWeight.w400,
              color: AppColors.alert,
            ),
          ),
      ],
    ),
    semanticsLabel: required ? '$text, 필수' : text,
    style: (large ? AppText.item : AppText.itemSub).copyWith(
      fontWeight: FontWeight.w600,
      color: AppColors.sub,
    ),
  );
}

/// 입력칸 아래 안내 · 확인 · 오류 문구. [visible] 이 false 면 자리는 유지하고 흐리게 사라져
/// 입력 중에 아래 칸이 움직이지 않는다.
class InputNote extends StatelessWidget {
  const InputNote(
    this.text, {
    super.key,
    this.error = false,
    this.success = false,
    this.visible = true,
  });

  final String text;
  final bool error;
  final bool success;
  final bool visible;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: visible ? 1 : 0,
    duration: AppMotion.field,
    curve: AppMotion.curve,
    // 문구가 바뀌면 겹쳐서 흐리게 교체한다.
    child: AnimatedSwitcher(
      duration: AppMotion.field,
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.curve.flipped,
      layoutBuilder: (now, old) =>
          Stack(alignment: Alignment.topLeft, children: [...old, ?now]),
      child: Semantics(
        key: ValueKey(text),
        // 확인 결과와 오류는 나타날 때 낭독기가 바로 읽는다.
        liveRegion: error || success,
        child: KeepWordsText(
          text,
          style: AppText.itemSub.copyWith(
            color: error
                ? AppColors.alert
                : success
                ? AppColors.primary
                : null,
          ),
        ),
      ),
    ),
  );
}
