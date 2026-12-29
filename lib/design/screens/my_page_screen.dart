import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/member_card.dart';
import '../../widgets/menu_row.dart';
import '../../widgets/top_nav.dart';
import '../sample_member.dart';
import '../store_parts.dart';
import 'edit_info_screen.dart';
import 'home_tabs.dart';

/// 마이페이지(Figma 45:2426). 모양과 문구는 시안, 동작은 명세(F-MYINFO · R-MYPAGE)를 따른다.
/// 하단 메뉴는 `HomeSampleTabs` 가 보인다.
class MyPageSampleScreen extends StatefulWidget {
  const MyPageSampleScreen({super.key, this.member = const SampleMember()});

  final SampleMember member;

  @override
  State<MyPageSampleScreen> createState() => _MyPageSampleScreenState();
}

class _MyPageSampleScreenState extends State<MyPageSampleScreen> {
  late var _member = widget.member;

  /// 저장한 이름은 돌아왔을 때 회원 카드에 보인다.
  void _edit() => appNav.push<void>(
    AppScreen.search,
    args: EditInfoSampleScreen(
      member: _member,
      onSaved: (member) => setState(() => _member = member),
    ),
  );

  /// 로그아웃하면 이동 기록을 비우고 홈을 연다(NAV-10).
  Future<void> _logout() async {
    if (await appNav.popup(title: '로그아웃하시겠습니까?')) openHome();
  }

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: const TopNav(title: '마이페이지'),
    line: false, // 시안에 없다(2026-12-29 오너 결정).
    sections: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
            child: MemberCard(
              name: _member.name,
              email: _member.email,
              phone: _member.phone,
            ),
          ),
          MenuRow('내정보 수정 / 탈퇴', top: 32, onTap: _edit),
          // 아직 시안이 없다. 화면을 만들면 여기의 onTap 에 연결한다.
          const MenuRow('환경설정', onTap: noop),
          const MenuRow('버전정보', value: sampleVersion),
          MenuRow.last('로그아웃', onTap: _logout),
        ],
      ),
    ],
  );
}
