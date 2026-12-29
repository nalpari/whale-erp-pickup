import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../widgets/menu_row.dart';
import '../../widgets/top_nav.dart';
import '../store_parts.dart';
import '../terms_sheet.dart';

/// 이용약관(Figma 46:3819). 모양과 문구는 시안, 동작은 명세(F-TERMSV · PL-MEMBER)를 따른다.
class TermsSampleScreen extends StatelessWidget {
  const TermsSampleScreen({super.key});

  static const _terms = [
    '서비스 이용약관',
    '개인정보 처리방침',
    '위치기반서비스 이용약관',
    '전자금융거래 이용약관',
    '마케팅 정보 수신 동의',
    // 명세에는 없다(MBR-50). 개발할 때 뺀다.
    '[카드 등록] 개인정보 제3자 제공 동의',
    '오픈소스 라이선스',
  ];

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: TopNav(title: '이용약관', onBack: appNav.back),
    sections: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final name in _terms)
            MenuRow(name, onTap: () => readTerms(name)),
        ],
      ),
    ],
  );
}
