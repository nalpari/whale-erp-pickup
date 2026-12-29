import 'package:flutter/material.dart';

import '../../app_version.dart';
import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../member_rules.dart';
import '../member_scope.dart';

/// 마이페이지 탭 내용(F-MYINFO). 머리줄과 아래 탭은 HomeShell 이 그린다.
class MyPage extends StatelessWidget {
  const MyPage({super.key});

  Future<void> _logout(BuildContext context) async {
    final session = MemberScope.read(context);
    if (!await appNav.confirm('로그아웃 하시겠습니까?')) return;
    // 화면을 먼저 비회원으로 바꾼다 — 그사이 누른 화면이 만료 안내를 보이지 않게.
    session.value = null;
    appNav.goTab(AppScreen.home);
    await session.api.logout();
  }

  @override
  Widget build(BuildContext context) {
    final member = MemberScope.of(context).value;
    if (member == null) return const SizedBox.shrink();
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.cardTop, AppColors.cardBottom],
            ),
            borderRadius: BorderRadius.circular(36),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 23,
                backgroundColor: Color(0xFFCCD3E1),
                child: Icon(Icons.person_outline, color: AppColors.cardTop),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: DefaultTextStyle(
                  style: AppText.body.copyWith(color: Colors.white),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${member.name}님',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(member.email),
                      Text(maskPhone(member.phone)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        MenuRow('내정보 수정 / 탈퇴', onTap: () => appNav.push(AppScreen.editInfo)),
        MenuRow('환경설정', onTap: () => appNav.push(AppScreen.settings)),
        MenuRow('약관 및 정책', onTap: () => appNav.push(AppScreen.terms)),
        const MenuRow('버전정보', value: appVersion),
        MenuRow('로그아웃', arrow: false, onTap: () => _logout(context)),
      ],
    );
  }
}

/// 이름과 「>」 한 줄.
class MenuRow extends StatelessWidget {
  const MenuRow(
    this.title, {
    super.key,
    this.onTap,
    this.value,
    this.arrow = true,
  });

  final String title;
  final VoidCallback? onTap;
  final String? value;
  final bool arrow;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 72),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppText.body.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          if (value != null) Text(value!, style: AppText.body),
          if (onTap != null && arrow)
            const Icon(Icons.chevron_right, color: AppColors.ink),
        ],
      ),
    ),
  );
}
