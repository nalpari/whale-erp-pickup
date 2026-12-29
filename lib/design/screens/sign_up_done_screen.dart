import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/pickup_logo.dart';
import '../../widgets/top_nav.dart';
import '../../widgets/white_card.dart';

/// 회원가입 완료 시안(Figma 2088:2463). 목록에서 바로 열면 시안의 예시 값을 보인다.
class SignUpDoneSampleScreen extends StatelessWidget {
  const SignUpDoneSampleScreen({
    super.key,
    this.email = 'hong@example.com',
    this.name = '홍길동',
    this.phone = '010 0000 0000',
  });

  final String email;
  final String name;
  final String phone;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Material(
      color: AppColors.page,
      child: Column(
        children: [
          const ColoredBox(
            color: Colors.white,
            child: SafeArea(bottom: false, child: TopNav(title: '회원가입 완료')),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                22,
                64,
                22,
                22 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: PickupLogo.dark()),
                  const SizedBox(height: 32),
                  const KeepWordsText(
                    '회원가입이 완료되었습니다.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      height: 1.4,
                      leadingDistribution: TextLeadingDistribution.even,
                      letterSpacing: -0.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 20),
                  WhiteCard(
                    // 시안의 18 · 24 에서 테두리 1 을 뺀다.
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 23,
                    ),
                    children: [
                      _row(context, '이메일', email),
                      const SizedBox(height: 12),
                      _row(context, '이름', name),
                      const SizedBox(height: 12),
                      _row(context, '휴대폰번호', phone),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // 가이드에는 홈이 없어 목록으로 돌아간다.
                  AppButton.look(
                    '홈 화면으로 이동',
                    ButtonLook.active,
                    onTap: () => appNav.goTab(AppScreen.home),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  /// 이름 칸의 너비를 글자 크기에 맞춰 늘려 세 줄의 값이 같은 자리에서 시작한다.
  static Widget _row(BuildContext context, String label, String value) =>
      MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(15) / 15 * 68,
              child: Text(
                label,
                style: AppText.item.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(width: 24),
            Expanded(child: KeepWordsText(value, style: AppText.item)),
          ],
        ),
      );
}
