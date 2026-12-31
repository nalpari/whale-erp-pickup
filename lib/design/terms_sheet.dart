import 'package:flutter/material.dart';

import '../navigation/app_nav.dart';
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/keep_words.dart';
import '../widgets/layer_sheet.dart';
import 'store_parts.dart';

/// 약관 본문을 바텀시트로 연다(F-TERMSV).
Future<void> readTerms(String title) =>
    appNav.layerSheet<void>(_TermsSheet(title));

/// 약관을 보이고 동의를 받는다. [동의]를 눌러야 true 다.
Future<bool> agreeTerms(String title) async =>
    await appNav.layerSheet<bool>(_TermsSheet(title, ask: true)) ?? false;

/// 시안에 없어 기존 시트 모양을 쓴다. 본문이 길면 본문만 스크롤하고 버튼은 늘 보인다.
class _TermsSheet extends StatelessWidget {
  const _TermsSheet(this.title, {this.ask = false});

  final String title;

  /// 읽기만 하지 않고 동의를 받는지.
  final bool ask;

  /// 닫히는 동안 다시 눌러도 아래 화면이 닫히지 않게 한다.
  static void _close(BuildContext context, bool agreed) {
    if (ModalRoute.isCurrentOf(context) ?? true) appNav.close(agreed);
  }

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: title,
    bottom: Row(
      spacing: AppSpace.buttons,
      children: [
        if (ask)
          Expanded(
            child: AppButton.look(
              '취소',
              ButtonLook.line,
              onTap: () => _close(context, false),
            ),
          ),
        Expanded(
          child: AppButton.look(
            ask ? '동의' : '확인',
            ButtonLook.active,
            onTap: () => _close(context, true),
          ),
        ),
      ],
    ),
    child: const Padding(
      padding: EdgeInsets.only(top: 24 - itemTrim, bottom: 34 - itemTrim),
      child: KeepWordsText('약관 본문은 준비 중입니다.', style: AppText.item),
    ),
  );
}
