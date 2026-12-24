import 'package:flutter/material.dart';

import 'app_theme.dart';

/// 높이 52 의 넓은 버튼. [onTap] 이 없으면 꺼진 모양이다.
class AppButton extends StatelessWidget {
  const AppButton(this.text, {super.key, this.onTap})
    : _back = AppColors.primary,
      _fore = Colors.white,
      _border = null;

  const AppButton.dark(this.text, {super.key, this.onTap})
    : _back = AppColors.ink,
      _fore = Colors.white,
      _border = null;

  const AppButton.soft(this.text, {super.key, this.onTap})
    : _back = AppColors.soft,
      _fore = AppColors.ink,
      _border = null;

  const AppButton.outline(this.text, {super.key, this.onTap})
    : _back = Colors.white,
      _fore = AppColors.ink,
      _border = AppColors.fieldLine;

  final String text;
  final VoidCallback? onTap;
  final Color _back;
  final Color _fore;
  final Color? _border;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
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
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Text(text, textAlign: TextAlign.center),
      ),
    );
  }
}
