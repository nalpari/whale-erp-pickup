import 'package:flutter/material.dart';

import '../navigation/app_nav.dart';
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/input_box.dart';
import '../widgets/input_text.dart';
import '../widgets/keep_words.dart';
import '../widgets/layer_sheet.dart';
import 'account_rules.dart';
import 'sample_member.dart';
import 'store_parts.dart';

/// 명세(F-MYINFO)의 문구. 현재 비밀번호가 틀렸을 때와 확인 값이 다를 때 보인다.
const _different = '일치하지 않습니다.';

/// 현재 비밀번호 확인 시트(Figma 75:3187). 맞게 입력하면 true 다.
Future<bool> checkPassword() async =>
    await appNav.layerSheet<bool>(const _CheckSheet(), drag: false) ?? false;

/// 비밀번호 재설정 시트(Figma 75:3332). 저장하면 안내를 보인다.
Future<void> resetPassword() async {
  final saved = await appNav.layerSheet<bool>(const _ResetSheet(), drag: false);
  if (saved ?? false) appNav.toast('비밀번호가 재설정되었습니다.');
}

/// 닫히는 동안 다시 눌러도 아래 화면이 닫히지 않게 한다.
void _close(BuildContext context, [bool? result]) {
  if (ModalRoute.isCurrentOf(context) ?? true) appNav.close(result);
}

/// 두 시트의 틀. 입력한 값이 있으면 닫기 전에 묻는다(NAV-13). [취소]는 바로 닫는다.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.title,
    required this.dirty,
    required this.ok,
    required this.onOk,
    required this.children,
  });

  final String title;
  final bool dirty;
  final String ok;
  final VoidCallback? onOk;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => BackScope(
    dirty: dirty,
    askLeave: askLeave,
    child: LayerSheet(
      title: title,
      scrollAll: MediaQuery.textScalerOf(context).scale(10) > 15,
      bottom: Row(
        spacing: 6,
        children: [
          Expanded(
            child: AppButton.look(
              '취소',
              ButtonLook.line,
              onTap: () => _close(context),
            ),
          ),
          Expanded(child: AppButton.look(ok, ButtonLook.active, onTap: onOk)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 24 - itemTrim, bottom: 34),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

/// 칸 아래 문구. 숨겨도 자리는 유지해 시트의 높이가 바뀌지 않는다.
Widget _note(String text, {required bool visible, bool success = false}) =>
    Padding(
      padding: const EdgeInsets.only(top: 10),
      child: ExcludeSemantics(
        excluding: !visible,
        child: InputNote(
          text,
          error: !success,
          success: success,
          visible: visible,
        ),
      ),
    );

class _CheckSheet extends StatefulWidget {
  const _CheckSheet();

  @override
  State<_CheckSheet> createState() => _CheckSheetState();
}

class _CheckSheetState extends State<_CheckSheet> {
  final _text = TextEditingController();
  bool _wrong = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _check() {
    if (_text.text == samplePassword) return _close(context, true);
    setState(() => _wrong = true);
  }

  @override
  Widget build(BuildContext context) => _Frame(
    title: '현재 비밀번호 확인',
    dirty: _text.text.isNotEmpty,
    ok: '비밀번호 재설정',
    onOk: _text.text.isEmpty ? null : _check,
    children: [
      KeepWordsText(
        '비밀번호를 재설정하려면\n현재 사용 중인 비밀번호를 입력해주세요',
        style: AppText.item.copyWith(
          fontWeight: FontWeight.w500,
          color: AppColors.sub,
        ),
      ),
      const SizedBox(height: 26 - itemTrim),
      InputBox(
        label: '현재 비밀번호',
        password: true,
        clearable: true,
        controller: _text,
        error: _wrong ? _different : null,
        inputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.password],
        onChanged: (_) => setState(() => _wrong = false),
      ),
      _note(_different, visible: _wrong),
    ],
  );
}

class _ResetSheet extends StatefulWidget {
  const _ResetSheet();

  @override
  State<_ResetSheet> createState() => _ResetSheetState();
}

class _ResetSheetState extends State<_ResetSheet> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  /// 확인 칸이 비면 문구가 사라지는 동안 바로 전 결과를 유지한다.
  bool _same = false;

  bool get _valid => passwordRule.hasMatch(_password.text);
  bool get _bad => _password.text.isNotEmpty && !_valid;
  bool get _compared => _confirm.text.isNotEmpty;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _refresh(String _) => setState(() {
    if (_compared) _same = _password.text == _confirm.text;
  });

  @override
  Widget build(BuildContext context) => _Frame(
    title: '비밀번호 재설정',
    dirty: _password.text.isNotEmpty || _compared,
    ok: '저장',
    onOk: _valid && _compared && _same ? () => _close(context, true) : null,
    children: [
      ..._field(
        '비밀번호',
        _password,
        error: _bad ? passwordGuide : null,
        action: TextInputAction.next,
      ),
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: InputNote(passwordGuide, error: _bad),
      ),
      const SizedBox(height: 24 - itemTrim),
      ..._field(
        '비밀번호 확인',
        _confirm,
        hint: passwordAgain,
        error: _compared && !_same ? _different : null,
        action: TextInputAction.done,
      ),
      _note(
        _same ? passwordSame : _different,
        visible: _compared,
        success: _same,
      ),
    ],
  );

  List<Widget> _field(
    String label,
    TextEditingController controller, {
    String? hint,
    String? error,
    required TextInputAction action,
  }) => [
    // 이름은 입력칸이 함께 읽는다.
    ExcludeSemantics(child: InputTitle(label, required: true, large: true)),
    const SizedBox(height: 16 - itemTrim),
    InputBox(
      label: label,
      required: true,
      hint: hint,
      password: true,
      clearable: true,
      controller: controller,
      error: error,
      inputAction: action,
      autofillHints: const [AutofillHints.newPassword],
      onChanged: _refresh,
    ),
  ];
}
