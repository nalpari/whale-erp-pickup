import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'keep_words.dart';
import 'motion.dart';

/// 기본 컴포넌트 시안의 버튼 모양(Figma 「Btn」).
enum ButtonLook {
  dark(AppColors.ink, Colors.white),
  active(AppColors.primary, Colors.white),
  pay(AppColors.pay, Colors.white),
  gray(AppColors.soft, AppColors.ink),
  line(Colors.white, AppColors.ink, border: AppColors.soft),

  /// 시안의 8r · 8r_Line — 모서리 8, 글자 14.
  darkSmall(AppColors.ink, Colors.white, small: true),
  lineSmall(
    Colors.white,
    AppColors.ink,
    border: AppColors.soft,
    small: true,
    weight: FontWeight.w400,
  );

  const ButtonLook(
    this.back,
    this.fore, {
    this.border,
    this.small = false,
    this.weight = FontWeight.w600,
  });

  final Color back;
  final Color fore;
  final Color? border;
  final bool small;
  final FontWeight weight;
}

/// 높이 52 의 넓은 버튼. [onTap] 이 없으면 꺼진 모양이다.
class AppButton extends StatelessWidget {
  const AppButton(this.text, {super.key, this.onTap, this.icon})
    : asset = null,
      _back = AppColors.primary,
      _fore = Colors.white,
      _border = null,
      _look = null;

  const AppButton.dark(this.text, {super.key, this.onTap, this.icon})
    : asset = null,
      _back = AppColors.ink,
      _fore = Colors.white,
      _border = null,
      _look = null;

  const AppButton.soft(this.text, {super.key, this.onTap, this.icon})
    : asset = null,
      _back = AppColors.soft,
      _fore = AppColors.ink,
      _border = null,
      _look = null;

  const AppButton.outline(this.text, {super.key, this.onTap, this.icon})
    : asset = null,
      _back = Colors.white,
      _fore = AppColors.ink,
      _border = AppColors.fieldLine,
      _look = null;

  /// 시안 모양. 누르는 동안 살짝 작아진다.
  AppButton.look(
    this.text,
    ButtonLook look, {
    super.key,
    this.onTap,
    this.asset,
  }) : icon = null,
       _back = look.back,
       _fore = look.fore,
       _border = look.border,
       _look = look;

  final String text;
  final VoidCallback? onTap;

  /// 글자 앞 아이콘.
  final IconData? icon;

  /// 글자 앞에 놓을 `assets/icons/` 의 24 크기 아이콘. 글자와 같은 색이다.
  final String? asset;
  final Color _back;
  final Color _fore;
  final Color? _border;
  final ButtonLook? _look;

  @override
  Widget build(BuildContext context) {
    final look = _look;
    final small = look?.small ?? false;
    final fontSize = small ? 14.0 : 15.0;
    final button = SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: _back,
          foregroundColor: _fore,
          disabledBackgroundColor: AppColors.soft,
          disabledForegroundColor: AppColors.muted,
          side: _border == null ? null : BorderSide(color: _border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(small ? 8 : 12),
          ),
          splashFactory: look == null ? null : NoSplash.splashFactory,
          // 켜지고 꺼질 때 색이 바뀌는 시간.
          animationDuration: look == null ? null : AppMotion.check,
          textStyle: TextStyle(
            fontFamily: AppText.family,
            fontSize: fontSize,
            fontWeight: look?.weight ?? FontWeight.w600,
            letterSpacing: look == null ? null : fontSize * -0.025,
          ),
        ),
        child: asset != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  AppIcon(
                    asset!,
                    size: 24,
                    color: onTap == null ? AppColors.muted : _fore,
                  ),
                  Flexible(child: KeepWordsText(text)),
                ],
              )
            : icon == null
            // 고객 앱이 쓰는 기존 버튼은 줄바꿈을 바꾸지 않는다.
            ? look == null
                  ? Text(text, textAlign: TextAlign.center)
                  : KeepWordsText(text, textAlign: TextAlign.center)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18),
                  const SizedBox(width: 6),
                  Flexible(child: Text(text)),
                ],
              ),
      ),
    );
    return look == null
        ? button
        : PressScale(enabled: onTap != null, child: button);
  }
}
