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
import 'brand_mark.dart';
import 'find_account_screen.dart';

/// 로그인(F-LGNAUT). 로그인을 마치면 로그인을 요청한 화면으로 돌아간다(NAV-07).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _keep = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_busy && isEmail(_email.text.trim()) && _password.text.isNotEmpty;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final session = MemberScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      session.value = await session.api.login(
        _email.text.trim(),
        _password.text,
        keep: _keep,
      );
      if (mounted) appNav.close(true);
    } on MemberError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      screen: AppScreen.login,
      busy: _busy,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 56, 22, 32),
        children: [
          const BrandMark(),
          const SizedBox(height: 36),
          AppField(
            controller: _email,
            hint: '이메일',
            semanticLabel: '이메일',
            keyboard: TextInputType.emailAddress,
            autofill: const [AutofillHints.username],
          ),
          const SizedBox(height: 8),
          AppField(
            controller: _password,
            hint: '비밀번호',
            semanticLabel: '비밀번호',
            password: true,
            autofill: const [AutofillHints.password],
            onSubmitted: _submit,
          ),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: Listenable.merge([_email, _password]),
            builder: (_, _) =>
                AppButton.dark('로그인', onTap: _canSubmit ? _submit : null),
          ),
          FieldNote(_error, error: true),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              MergeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: _keep,
                      onChanged: (v) => setState(() => _keep = v),
                    ),
                    const SizedBox(width: 6),
                    const Text('자동로그인', style: AppText.body),
                  ],
                ),
              ),
              Wrap(
                children: [
                  _link(
                    '아이디 찾기',
                    () =>
                        appNav.push(AppScreen.findAccount, args: FindTab.email),
                  ),
                  _link(
                    '비밀번호 찾기',
                    () => appNav.push(
                      AppScreen.findAccount,
                      args: FindTab.password,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppButton('회원가입', onTap: () => appNav.push(AppScreen.signUp)),
          const SizedBox(height: 14),
          // 비회원은 마이페이지를 열 수 없어 여기에서 약관을 본다(MBR-48).
          Center(child: _link('약관 및 정책', () => appNav.push(AppScreen.terms))),
        ],
      ),
    );
  }

  Widget _link(String text, VoidCallback onPressed) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.ink,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      minimumSize: const Size(44, 44),
      textStyle: const TextStyle(fontSize: 14),
    ),
    onPressed: onPressed,
    child: Text(text),
  );
}
