import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'keep_words.dart';

/// 마이페이지의 회원 카드(Figma 45:2670). 글이 길거나 크면 줄이 바뀌고 카드가 길어진다.
class MemberCard extends StatelessWidget {
  const MemberCard({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
  });

  final String name;
  final String email;

  /// 가운데를 가린 번호. 그대로 보인다.
  final String phone;

  static final _line = AppText.item.copyWith(color: Colors.white);

  @override
  Widget build(BuildContext context) => Container(
    // 시안의 여백(위 46 · 아래 42)에서 글자 줄의 위아래 여백을 뺀 값이다.
    padding: const EdgeInsets.fromLTRB(24, 39, 24, 36),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.member, AppColors.memberEnd],
      ),
      borderRadius: BorderRadius.circular(38),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          margin: const EdgeInsets.only(top: 7, right: 14),
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xCCFFFFFF),
            shape: BoxShape.circle,
          ),
          child: const AppIcon('user', size: 32, color: AppColors.member),
        ),
        Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$name님 ',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      keepWords(const TextSpan(text: '반갑습니다')),
                    ],
                  ),
                  style: _line.copyWith(fontSize: 18, letterSpacing: -0.45),
                ),
                // 15 크기 글자 줄은 22.5 가 23 으로 올림된다. 두 줄을 더해 시안의 45 가 되게 한다.
                Text(email, style: _line.copyWith(height: 22 / 15)),
                Text(phone, style: _line.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
