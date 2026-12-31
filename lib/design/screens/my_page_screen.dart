import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/member_card.dart';
import '../../widgets/menu_row.dart';
import '../../widgets/top_nav.dart';
import '../sample_member.dart';
import '../store_parts.dart';
import 'edit_info_screen.dart';
import 'home_tabs.dart';
import 'settings_screen.dart';
import 'terms_screen.dart';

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
  final _saved = sampleSettings();

  /// 저장한 이름은 돌아왔을 때 회원 카드에 보인다.
  void _edit() => appNav.push<void>(
    AppScreen.search,
    args: EditInfoSampleScreen(
      member: _member,
      onSaved: (member) => setState(() => _member = member),
    ),
  );

  /// 바꾼 설정은 다시 열어도 그대로다.
  void _settings() => appNav.push<void>(
    AppScreen.search,
    args: BackScope(
      screen: AppScreen.search,
      child: SettingsSampleScreen(values: _saved),
    ),
  );

  static void _terms() => appNav.push<void>(
    AppScreen.search,
    args: const BackScope(screen: AppScreen.search, child: TermsSampleScreen()),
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
            padding: const EdgeInsets.fromLTRB(
              AppSpace.edge,
              10,
              AppSpace.edge,
              0,
            ),
            child: MemberCard(
              name: _member.name,
              email: _member.email,
              phone: _member.phone,
            ),
          ),
          MenuRow('내정보 수정 / 탈퇴', top: 32, onTap: _edit),
          MenuRow('환경설정', onTap: _settings),
          const MenuRow('약관 및 정책', onTap: _terms),
          const MenuRow('버전정보', value: sampleVersion),
          MenuRow.last('로그아웃', onTap: _logout),
        ],
      ),
    ],
  );
}
