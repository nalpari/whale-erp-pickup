import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'motion.dart';

/// 입력칸(Figma 「Input Box」). [password] 면 오른쪽 눈 아이콘으로 글자를 보이거나 숨긴다.
class InputBox extends StatefulWidget {
  const InputBox({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.readOnly = false,
    this.password = false,
    this.keyboardType,
    this.onChanged,
  });

  /// 화면 낭독기가 읽는 이름. 화면에는 보이지 않는다.
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final bool readOnly;
  final bool password;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  @override
  State<InputBox> createState() => _InputBoxState();
}

class _InputBoxState extends State<InputBox> {
  final _focus = FocusNode();
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.field,
    curve: AppMotion.curve,
    constraints: const BoxConstraints(minHeight: 52),
    decoration: BoxDecoration(
      color: widget.readOnly ? AppColors.readonly : Colors.white,
      border: Border.all(
        color: _focus.hasFocus && !widget.readOnly
            ? AppColors.primary
            : AppColors.soft,
      ),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            label: widget.label,
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              readOnly: widget.readOnly,
              obscureText: widget.password && _hidden,
              // 비밀번호는 자판이 기억하지 않게 한다.
              autocorrect: !widget.password,
              enableSuggestions: !widget.password,
              keyboardType: widget.keyboardType,
              onChanged: widget.onChanged,
              cursorColor: AppColors.primary,
              style: AppText.item,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: EdgeInsets.fromLTRB(
                  13,
                  13,
                  widget.password ? 0 : 13,
                  13,
                ),
                hintText: widget.hint,
                hintStyle: AppText.item.copyWith(color: AppColors.hint),
              ),
            ),
          ),
        ),
        if (widget.password)
          Tappable(
            onTap: () => setState(() => _hidden = !_hidden),
            label: _hidden ? '비밀번호 보기' : '비밀번호 숨기기',
            scale: 1,
            child: SizedBox.square(
              dimension: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  FadeMark(visible: !_hidden, child: _eye('eye_on')),
                  FadeMark(visible: _hidden, child: _eye('eye_off')),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  static Widget _eye(String name) =>
      AppIcon(name, size: 16, color: AppColors.eye);
}
