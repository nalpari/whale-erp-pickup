import 'package:flutter/material.dart';

import '../../widgets/app_theme.dart';
import '../../widgets/whale_logo.dart';
import '../member_api.dart';
import 'terms_sheet.dart';

/// 로그인 · 가입 완료 화면의 로고.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'WHALE PICKUP ORDER',
    excludeSemantics: true,
    child: const Column(
      children: [
        WhaleLogo(),
        SizedBox(height: 6),
        Text(
          'WHALE',
          style: TextStyle(
            fontSize: 38,
            height: 1.1,
            fontWeight: FontWeight.w900,
            color: AppColors.ink,
          ),
        ),
        Text(
          'PICKUP ORDER',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ],
    ),
  );
}

/// 로그인 전 화면 아래의 약관 연결.
class MemberFooter extends StatelessWidget {
  const MemberFooter({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 40),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('WHALE PICKUP ORDER', style: AppText.label),
        Wrap(
          children: [
            _link(context, '이용약관', TermsType.service),
            const SizedBox(width: 16),
            _link(context, '개인정보처리방침', TermsType.privacyPolicy),
          ],
        ),
        const Text(
          'Copyright © WHALE. All rights reserved.',
          style: AppText.small,
        ),
      ],
    ),
  );

  Widget _link(BuildContext context, String text, TermsType type) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.label,
      padding: EdgeInsets.zero,
      minimumSize: const Size(44, 44),
    ),
    onPressed: () => showTermsSheet(context, type),
    child: Text(text),
  );
}
