import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/app_theme.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/pickup_logo.dart';

/// 스플래시 시안(Figma 3:120). 참고용이라 다음 화면으로 넘어가지 않는다.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          color: AppColors.navy,
          child: Padding(
            // 위 86 = 시안의 상태바 54 + 본문 여백 32. 기기 크기와 관계없이
            // 로고가 화면 가운데보다 31 아래에 온다.
            padding: EdgeInsets.fromLTRB(24, 86, 24, 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: PickupLogo()),
                SizedBox(height: 8),
                KeepWordsText(
                  '빠르고 편리한 픽업 주문',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    // 글자 크기의 -2.5%
                    letterSpacing: -0.375,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
