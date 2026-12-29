import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screen_frame.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form_parts.dart';
import '../member_api.dart';
import '../member_rules.dart';
import '../member_scope.dart';

/// 내정보 수정(F-MYINFO). 이메일 · 이름 · 휴대폰번호는 읽기만 한다(MBR-30 · 32 · 33).
class EditInfoScreen extends StatelessWidget {
  const EditInfoScreen({super.key});

  Future<void> _resetPassword() async {
    final current = await appNav.sheet<String>(const _CurrentPasswordSheet());
    if (current == null) return;
    final saved = await appNav.sheet<bool>(_NewPasswordSheet(current: current));
    if (saved == true) await appNav.alert('비밀번호가 재설정 되었습니다.');
  }

  @override
  Widget build(BuildContext context) {
    final member = MemberScope.of(context).value;
    return ScreenFrame(
      screen: AppScreen.editInfo,
      action: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          minimumSize: const Size(44, 34),
        ),
        onPressed: () => appNav.push(AppScreen.withdraw),
        child: const Text('회원탈퇴'),
      ),
      child: member == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
              children: [
                FormCard(
                  children: [
                    ReadOnlyField('이메일', member.email),
                    const FieldLabel('비밀번호'),
                    AppButton.soft('비밀번호 재설정', onTap: _resetPassword),
                    const SizedBox(height: 18),
                    ReadOnlyField('이름', member.name),
                    ReadOnlyField('휴대폰번호', formatPhone(member.phone)),
                  ],
                ),
              ],
            ),
    );
  }
}

class ReadOnlyField extends StatelessWidget {
  const ReadOnlyField(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          decoration: BoxDecoration(
            color: AppColors.page,
            border: Border.all(color: AppColors.fieldLine),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            value,
            style: AppText.body.copyWith(color: AppColors.label),
          ),
        ),
      ],
    ),
  );
}

class _SheetButtons extends StatelessWidget {
  const _SheetButtons(this.ok, {this.onTap});

  final String ok;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28),
    child: Row(
      children: [
        Expanded(child: AppButton.outline('취소', onTap: appNav.back)),
        const SizedBox(width: 8),
        Expanded(child: AppButton(ok, onTap: onTap)),
      ],
    ),
  );
}

class _CurrentPasswordSheet extends StatefulWidget {
  const _CurrentPasswordSheet();

  @override
  State<_CurrentPasswordSheet> createState() => _CurrentPasswordSheetState();
}

class _CurrentPasswordSheetState extends State<_CurrentPasswordSheet> {
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() => _error = null));
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _password.text.isEmpty) return;
    final password = _password.text;
    setState(() => _busy = true);
    try {
      await MemberScope.read(context).api.checkPassword(password);
      if (mounted) appNav.close(password);
    } on MemberError catch (e) {
      if (mounted && e != MemberError.signedOut) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => BackScope(
    dirty: _password.text.isNotEmpty,
    busy: _busy,
    child: SheetBody(
      title: '현재 비밀번호 확인',
      children: [
        const Text('비밀번호를 재설정하려면 현재 비밀번호가 필요합니다.', style: AppText.body),
        const SizedBox(height: 16),
        AppField(
          controller: _password,
          hint: '현재 비밀번호',
          semanticLabel: '현재 비밀번호',
          password: true,
          error: _error != null,
          onSubmitted: _submit,
        ),
        FieldNote(_error, error: true),
        _SheetButtons(
          '비밀번호 재설정',
          onTap: _busy || _password.text.isEmpty ? null : _submit,
        ),
      ],
    ),
  );
}

class _NewPasswordSheet extends StatefulWidget {
  const _NewPasswordSheet({required this.current});

  final String current;

  @override
  State<_NewPasswordSheet> createState() => _NewPasswordSheetState();
}

class _NewPasswordSheetState extends State<_NewPasswordSheet> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
    _confirm.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await MemberScope.read(context).api
          .changePassword(widget.current, _password.text);
      if (mounted) appNav.close(true);
    } on MemberError catch (e) {
      if (mounted && e != MemberError.signedOut) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final match = _confirm.text.isNotEmpty && _confirm.text == _password.text;
    return BackScope(
      dirty: _password.text.isNotEmpty || _confirm.text.isNotEmpty,
      busy: _busy,
      child: SheetBody(
        title: '비밀번호 재설정',
        children: [
          const FieldLabel('새 비밀번호', required: true),
          AppField(
            controller: _password,
            error: passwordError(_password.text) != null,
            hint: '영문+숫자+특수문자 8~20자',
            semanticLabel: '새 비밀번호',
            password: true,
          ),
          FieldNote(passwordError(_password.text), error: true),
          const SizedBox(height: 18),
          const FieldLabel('비밀번호 확인', required: true),
          AppField(
            controller: _confirm,
            error: confirmError(_confirm.text, _password.text) != null,
            hint: '비밀번호 재입력',
            semanticLabel: '비밀번호 확인',
            password: true,
          ),
          FieldNote(confirmError(_confirm.text, _password.text), error: true),
          FieldNote(match ? '비밀번호 확인 일치' : null),
          FieldNote(_error, error: true),
          _SheetButtons(
            '저장',
            onTap: !_busy && match && isPassword(_password.text)
                ? _submit
                : null,
          ),
        ],
      ),
    );
  }
}
