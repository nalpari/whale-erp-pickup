import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../widgets/member_card.dart';
import '../../widgets/menu_row.dart';
import '../../widgets/top_nav.dart';
import '../sample_member.dart';
import '../store_parts.dart';
import 'home_tabs.dart';

/// 마이페이지(Figma 45:2426). 모양과 문구는 시안, 동작은 명세(F-MYINFO · R-MYPAGE)를 따른다.
/// 하단 메뉴는 `HomeSampleTabs` 가 보인다.
class MyPageSampleScreen extends StatelessWidget {
  const MyPageSampleScreen({super.key, this.member = const SampleMember()});

  final SampleMember member;

  /// 로그아웃하면 이동 기록을 비우고 홈을 연다(NAV-10).
  Future<void> _logout() async {
    if (await appNav.popup(title: '로그아웃하시겠습니까?')) openHome();
  }

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: const TopNav(title: '마이페이지'),
    sections: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            // 머리줄 아래 선(1)까지 더해 시안의 간격 10 이 된다.
            padding: const EdgeInsets.fromLTRB(22, 9, 22, 0),
            child: MemberCard(
              name: member.name,
              email: member.email,
              phone: member.phone,
            ),
          ),
          // 두 화면은 아직 시안이 없다. 화면을 만들면 여기의 onTap 에 연결한다.
          const MenuRow('내정보 수정 / 탈퇴', top: 32, onTap: noop),
          const MenuRow('환경설정', onTap: noop),
          const MenuRow('버전정보', value: sampleVersion),
          MenuRow.last('로그아웃', onTap: _logout),
        ],
      ),
    ],
  );
}
