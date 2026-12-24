import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';

/// 흰 카드 하나. 입력 칸 묶음을 감싼다.
class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text.rich(
      TextSpan(
        text: text,
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppColors.error),
            ),
        ],
      ),
      style: AppText.label,
    ),
  );
}

class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.controller,
    this.hint,
    this.enabled = true,
    this.password = false,
    this.error = false,
    this.digitsOnly = false,
    this.keyboard,
    this.maxLength,
    this.trailing,
    this.semanticLabel,
    this.autofill,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? hint;
  final bool enabled;
  final bool password;
  final bool error;
  final bool digitsOnly;
  final TextInputType? keyboard;
  final int? maxLength;
  final Widget? trailing;
  final String? semanticLabel;
  final Iterable<String>? autofill;
  final VoidCallback? onSubmitted;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );
    final line = widget.error ? AppColors.error : AppColors.fieldLine;
    return Semantics(
      label: widget.semanticLabel,
      child: TextField(
        controller: widget.controller,
        enabled: widget.enabled,
        obscureText: widget.password && _hidden,
        autocorrect: false,
        enableSuggestions: !widget.password,
        autofillHints: widget.autofill,
        keyboardType:
            widget.keyboard ??
            (widget.digitsOnly ? TextInputType.number : null),
        inputFormatters: [
          if (widget.digitsOnly) FilteringTextInputFormatter.digitsOnly,
          if (widget.maxLength != null)
            LengthLimitingTextInputFormatter(widget.maxLength),
        ],
        onSubmitted: (_) => widget.onSubmitted?.call(),
        style: AppText.body,
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: AppText.body.copyWith(color: AppColors.muted),
          filled: true,
          fillColor: widget.enabled ? Colors.white : AppColors.page,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 15,
          ),
          enabledBorder: border(line),
          disabledBorder: border(AppColors.fieldLine),
          focusedBorder: border(
            widget.error ? AppColors.error : AppColors.primary,
          ),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 44,
          ),
          suffixIcon: widget.password
              ? IconButton(
                  tooltip: _hidden ? '비밀번호 표시' : '비밀번호 숨기기',
                  onPressed: () => setState(() => _hidden = !_hidden),
                  icon: Icon(
                    _hidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: AppColors.muted,
                  ),
                )
              : widget.trailing,
        ),
      ),
    );
  }
}

/// 입력 칸 아래 한 줄 안내. 비어 있으면 자리를 차지하지 않는다.
class FieldNote extends StatelessWidget {
  const FieldNote(this.text, {super.key, this.error = false});

  final String? text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text!,
          style: AppText.small.copyWith(color: error ? AppColors.error : null),
        ),
      ),
    );
  }
}

/// 네모 체크 한 줄.
class CheckRow extends StatelessWidget {
  const CheckRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.trailing,
  });

  final bool value;

  /// null 이면 누를 수 없다.
  final ValueChanged<bool>? onChanged;
  final Widget label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: MergeSemantics(
          child: InkWell(
            onTap: onChanged == null ? null : () => onChanged!(!value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Checkbox(
                    value: value,
                    onChanged: onChanged == null ? null : (v) => onChanged!(v!),
                    side: const BorderSide(color: AppColors.fieldLine),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  const SizedBox(width: 4),
                  Expanded(child: label),
                ],
              ),
            ),
          ),
        ),
      ),
      ?trailing,
    ],
  );
}

/// 바텀시트 안쪽 틀. 키보드가 올라오면 함께 올라간다.
class SheetBody extends StatelessWidget {
  const SheetBody({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      22,
      24,
      22,
      // 키보드가 없을 때는 휴대전화 아래쪽 내비게이션 영역을 비운다.
      22 +
          MediaQuery.viewInsetsOf(context).bottom +
          MediaQuery.paddingOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.title),
        const Divider(height: 28, color: AppColors.line),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ),
      ],
    ),
  );
}
