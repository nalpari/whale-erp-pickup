import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInputFormatter;

import 'app_icon.dart';
import 'app_theme.dart';
import 'input_text.dart';
import 'motion.dart';

/// 입력칸(Figma 「Input Box」). [password] 면 오른쪽 눈 아이콘으로 글자를 보이거나 숨긴다.
/// [showLabel] 이면 위에 이름을 표시한다.
class InputBox extends StatefulWidget {
  const InputBox({
    super.key,
    required this.label,
    this.showLabel = false,
    this.required = false,
    this.error,
    this.timeLeft,
    this.hint,
    this.controller,
    this.enabled = true,
    this.readOnly = false,
    this.password = false,
    this.keyboardType,
    this.inputFormatters,
    this.inputAction,
    this.autofillHints,
    this.onChanged,
    this.focusNode,
    this.nextFocus,
    this.lines = 1,
  });

  /// 화면 낭독기가 읽는 이름. [showLabel] 이 아니면 화면에는 보이지 않는다.
  final String label;
  final bool showLabel;

  /// 필수 칸. 이름 옆에 * 를 표시하고 낭독기가 「필수」라고 읽는다.
  final bool required;

  /// 입력 오류. 있으면 테두리가 붉어지고 낭독기가 칸과 함께 읽는다.
  /// 화면에 보이는 문구는 [InputNote] 로 따로 넣는다(시안은 버튼 아래에 있다).
  final String? error;

  /// 오른쪽에 표시하는 남은 시간(인증번호).
  final Duration? timeLeft;
  final String? hint;
  final TextEditingController? controller;

  /// 끄면 입력할 수 없고 바탕이 흐려진다. 앞 칸을 마쳐야 켜지는 칸에 쓴다.
  final bool enabled;
  final bool readOnly;
  final bool password;
  final TextInputType? keyboardType;

  /// 입력할 수 있는 글자와 길이를 제한한다.
  final List<TextInputFormatter>? inputFormatters;

  /// 키보드 오른쪽 아래 버튼(다음 · 완료). 다음이면 다음 입력칸으로, 완료면 키보드를 내린다.
  final TextInputAction? inputAction;
  final List<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  /// 「다음」을 누르면 갈 칸. 바로 아래에 버튼이 있으면 버튼으로 가지 않게 넣는다.
  final FocusNode? nextFocus;

  /// 보이는 줄 수. 넘으면 칸 안에서 스크롤한다.
  final int lines;

  @override
  State<InputBox> createState() => _InputBoxState();
}

class _InputBoxState extends State<InputBox> {
  late final _focus = widget.focusNode ?? FocusNode();
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.showLabel
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 이름은 입력칸이 함께 읽는다.
            ExcludeSemantics(
              child: InputTitle(widget.label, required: widget.required),
            ),
            const SizedBox(height: 8),
            _box(),
          ],
        )
      : _box();

  Widget _box() => AnimatedContainer(
    duration: AppMotion.field,
    curve: AppMotion.curve,
    constraints: const BoxConstraints(minHeight: 52),
    decoration: BoxDecoration(
      color: widget.readOnly || !widget.enabled
          ? AppColors.readonly
          : Colors.white,
      border: Border.all(
        color: widget.error != null
            ? AppColors.alert
            : _focus.hasFocus && !widget.readOnly
            ? AppColors.primary
            : AppColors.soft,
      ),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            label: [
              widget.label,
              if (widget.required) '필수',
              if (widget.error != null) '오류, ${widget.error}',
            ].join(', '),
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              enabled: widget.enabled,
              readOnly: widget.readOnly,
              obscureText: widget.password && _hidden,
              // 비밀번호는 자판이 기억하지 않게 한다.
              autocorrect: !widget.password,
              enableSuggestions: !widget.password,
              maxLines: widget.lines,
              minLines: widget.lines,
              keyboardType: widget.keyboardType,
              inputFormatters: widget.inputFormatters,
              textInputAction: widget.inputAction,
              autofillHints: widget.autofillHints,
              onChanged: widget.onChanged,
              onEditingComplete: widget.nextFocus?.requestFocus,
              cursorColor: AppColors.primary,
              style: widget.enabled
                  ? AppText.item
                  : AppText.item.copyWith(color: AppColors.hint),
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
                  widget.password || widget.timeLeft != null ? 0 : 13,
                  13,
                ),
                hintText: widget.hint,
                hintStyle: AppText.item.copyWith(color: AppColors.hint),
              ),
            ),
          ),
        ),
        if (widget.timeLeft case final left?)
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 13),
            child: Text(
              '${left.inMinutes}:${'${left.inSeconds % 60}'.padLeft(2, '0')}',
              semanticsLabel:
                  '남은 시간 ${left.inMinutes}분 ${left.inSeconds % 60}초',
              style: AppText.item.copyWith(color: AppColors.alert),
            ),
          ),
        if (widget.password)
          Tappable(
            onTap: widget.enabled
                ? () => setState(() => _hidden = !_hidden)
                : null,
            label: '${widget.label} ${_hidden ? '보기' : '숨기기'}',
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
