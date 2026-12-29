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
import 'terms_sheet.dart';

/// 문자 발송을 붙이기 전까지 쓰는 임시 인증번호. 문자를 보내지 않고 화면에 번호를 표시한다.
/// 배포 전에 문자 발송 API 로 바꾸고 이 값을 삭제한다. 서버는 아직 인증번호를 확인하지 않는다.
const _tempPhoneCode = '1234';

/// 회원가입(F-SIGNUP). 본인인증을 붙이기 전이라 이름 · 휴대폰번호를 직접 입력한다(MBR-12).
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  static final _requiredTerms = TermsType.values
      .where((t) => t.requiredAtSignUp)
      .toList();

  /// 화면을 열 때 버전을 받는 약관. 마케팅은 선택이지만 동의하면 버전을 함께 보낸다.
  static final _versioned = [..._requiredTerms, TermsType.marketing];

  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _phoneCode = TextEditingController();

  /// 인증번호를 받은 휴대폰번호. 번호를 고치면 비우고 다시 인증한다.
  String? _codePhone;
  bool _phoneOk = false;
  String? _wrongCode;

  /// 중복확인을 마친 이메일. 이메일을 고치면 다시 확인해야 한다.
  String? _checkedEmail;
  String? _emailError;
  String? _submitError;
  final _agreed = <TermsType>{};
  bool _over14 = false;
  bool _push = false;
  bool _sms = false;
  bool _busy = false;
  bool _checking = false;

  /// 화면을 열 때 받은 약관. [보기] 와 가입이 같은 것을 써서 본 버전과 동의한 버전이 같다.
  final _terms = <TermsType, Terms>{};
  bool _loadStarted = false;

  List<TextEditingController> get _inputs => [
    _email,
    _password,
    _confirm,
    _name,
    _phone,
    _phoneCode,
  ];

  bool get _emailOk =>
      _checkedEmail != null && _checkedEmail == _email.text.trim();
  bool get _codeSent => _codePhone != null;
  bool get _codeWrong => _wrongCode != null && _wrongCode == _phoneCode.text;
  bool get _dirty =>
      _inputs.any((c) => c.text.isNotEmpty) ||
      _agreed.isNotEmpty ||
      _over14 ||
      _push ||
      _sms;
  bool get _allRequired => _agreed.length == _requiredTerms.length && _over14;
  bool get _allChecked => _allRequired && _push && _sms;
  bool get _canSubmit =>
      !_busy &&
      _emailOk &&
      isPassword(_password.text) &&
      _password.text == _confirm.text &&
      _name.text.trim().isNotEmpty &&
      _phoneOk &&
      _allRequired &&
      _termsReady;

  /// 약관을 모두 받은 뒤에 동의할 수 있다 — 보지 못한 버전에 동의하지 않게.
  bool get _termsReady => _terms.length == _versioned.length;

  @override
  void initState() {
    super.initState();
    for (final c in _inputs) {
      c.addListener(_refresh);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadStarted) return;
    _loadStarted = true;
    _loadVersions();
  }

  @override
  void dispose() {
    for (final c in _inputs) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() {
    if (_codeSent && _codePhone != _phone.text) {
      _codePhone = null;
      _phoneOk = false;
      _phoneCode.clear();
    }
    setState(() {
      _submitError = null;
      if (!_emailOk) _checkedEmail = null;
      if (_email.text.trim() != _takenEmail) _emailError = null;
    });
  }

  String? _takenEmail;

  Future<void> _loadVersions() async {
    final api = MemberScope.read(context).api;
    for (final type in _versioned) {
      final terms = await loadOrLeave(this, () => api.terms(type));
      if (terms == null || !mounted) return;
      setState(() => _terms[type] = terms);
    }
  }

  Future<void> _checkEmail() async {
    final email = _email.text.trim();
    setState(() => _checking = true);
    final bool free;
    try {
      free = await MemberScope.read(context).api.isEmailAvailable(email);
    } on MemberError catch (e) {
      if (mounted && email == _email.text.trim()) {
        setState(() => _emailError = e.message);
      }
      return;
    } finally {
      if (mounted) setState(() => _checking = false);
    }
    // 확인하는 사이에 이메일을 고쳤으면 결과를 버린다.
    if (!mounted || email != _email.text.trim()) return;
    setState(() {
      _checkedEmail = free ? email : null;
      _takenEmail = free ? null : email;
      _emailError = free ? null : MemberError.emailTaken.message;
    });
  }

  void _sendCode() {
    _phoneCode.clear();
    setState(() {
      _codePhone = _phone.text;
      _wrongCode = null;
    });
  }

  void _verifyCode() => setState(() {
    _phoneOk = _phoneCode.text == _tempPhoneCode;
    if (!_phoneOk) _wrongCode = _phoneCode.text;
  });

  Future<void> _submit() async {
    if (_busy) return;
    // 기다리는 사이에 약관이 열리면 가입 화면 대신 그 바텀시트가 완료 화면으로 바뀐다.
    cancelTermsSheet();
    final session = MemberScope.read(context);
    final email = _email.text.trim();
    setState(() {
      _busy = true;
      _submitError = null;
    });
    try {
      session.value = await session.api.signUp(
        SignUpInput(
          email: email,
          password: _password.text,
          name: _name.text.trim(),
          phone: _phone.text,
          termsVersions: {for (final t in _terms.values) t.type: t.version},
          marketingPush: _push,
          marketingSms: _sms,
        ),
      );
      if (mounted) appNav.replace(AppScreen.signUpDone);
    } on MemberError catch (e) {
      if (!mounted) return;
      setState(() {
        if (e == MemberError.emailTaken) {
          _takenEmail = email;
          // 응답을 기다리는 사이에 이메일을 고쳤으면 고친 이메일에는 표시하지 않는다.
          if (email == _email.text.trim()) {
            _checkedEmail = null;
            _emailError = e.message;
          }
        }
        if (e == MemberError.termsChanged) {
          _agreed.clear();
          _push = _sms = false;
          _terms.clear();
        }
        _submitError = e.message;
      });
      if (e == MemberError.termsChanged) await _loadVersions();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final match = _confirm.text.isNotEmpty && _confirm.text == _password.text;
    return ScreenFrame(
      screen: AppScreen.signUp,
      dirty: _dirty,
      busy: _busy,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
        children: [
          FormCard(
            children: [
              const FieldLabel('이메일', required: true),
              AppField(
                controller: _email,
                hint: '이메일',
                semanticLabel: '이메일',
                keyboard: TextInputType.emailAddress,
                autofill: const [AutofillHints.newUsername],
                error: _emailError != null,
              ),
              const SizedBox(height: 8),
              AppButton(
                '중복확인',
                onTap: !_checking && isEmail(_email.text.trim()) && !_emailOk
                    ? _checkEmail
                    : null,
              ),
              FieldNote(
                _emailError ??
                    (_emailOk
                        ? '사용가능한 이메일입니다.'
                        : '아이디로 사용할 이메일입니다. 중복확인을 마치면 다음 칸을 입력할 수 있습니다.'),
                error: _emailError != null,
              ),
            ],
          ),
          FormCard(
            children: [
              const FieldLabel('비밀번호', required: true),
              AppField(
                controller: _password,
                error: passwordError(_password.text) != null,
                enabled: _emailOk,
                hint: '영문+숫자+특수문자 8~20자',
                semanticLabel: '비밀번호',
                password: true,
                autofill: const [AutofillHints.newPassword],
              ),
              FieldNote(passwordError(_password.text), error: true),
              const SizedBox(height: 18),
              const FieldLabel('비밀번호 확인', required: true),
              AppField(
                controller: _confirm,
                error: confirmError(_confirm.text, _password.text) != null,
                enabled: _emailOk,
                hint: '비밀번호 재입력',
                semanticLabel: '비밀번호 확인',
                password: true,
              ),
              FieldNote(
                confirmError(_confirm.text, _password.text),
                error: true,
              ),
              FieldNote(match ? '비밀번호 확인 일치 ✓' : null),
            ],
          ),
          FormCard(
            children: [
              const FieldLabel('이름', required: true),
              AppField(
                controller: _name,
                enabled: _emailOk,
                hint: '이름',
                maxLength: 50,
                semanticLabel: '이름',
              ),
              const SizedBox(height: 18),
              const FieldLabel('휴대폰번호', required: true),
              AppField(
                controller: _phone,
                error: phoneError(_phone.text) != null,
                enabled: _emailOk,
                hint: '- 제외하고 입력',
                semanticLabel: '휴대폰번호',
                digitsOnly: true,
                maxLength: 11,
              ),
              FieldNote(phoneError(_phone.text), error: true),
              const SizedBox(height: 8),
              AppButton(
                _codeSent ? '인증번호 다시 받기' : '인증번호 받기',
                onTap: _emailOk && isPhone(_phone.text) && !_phoneOk
                    ? _sendCode
                    : null,
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                children: [
                  const FieldLabel('인증번호', required: true),
                  if (_emailOk && _codeSent && !_phoneOk)
                    Semantics(
                      liveRegion: true,
                      child: const Text(
                        _tempPhoneCode,
                        style: AppText.body,
                        semanticsLabel: '임시 인증번호 1 2 3 4',
                      ),
                    ),
                ],
              ),
              AppField(
                controller: _phoneCode,
                enabled: _emailOk && _codeSent && !_phoneOk,
                hint: '4자리 입력',
                semanticLabel: '인증번호',
                digitsOnly: true,
                maxLength: 4,
                error: _codeWrong,
              ),
              const SizedBox(height: 8),
              AppButton(
                _phoneOk ? '인증 완료' : '확인',
                onTap:
                    _emailOk &&
                        _codeSent &&
                        !_phoneOk &&
                        _phoneCode.text.length == 4
                    ? _verifyCode
                    : null,
              ),
              FieldNote(
                _codeWrong
                    ? MemberError.codeMismatch.message
                    : (_phoneOk ? '휴대폰 인증이 완료되었습니다.' : null),
                error: _codeWrong,
              ),
            ],
          ),
          FormCard(
            children: [
              const FieldLabel('약관 동의', required: true),
              CheckRow(
                value: _allChecked,
                label: const Text('전체 동의', style: AppText.body),
                onChanged: !_termsReady
                    ? null
                    : (v) => setState(() {
                        _submitError = null;
                        _agreed.clear();
                        if (v) _agreed.addAll(_requiredTerms);
                        _over14 = _push = _sms = v;
                      }),
              ),
              const Divider(color: AppColors.line),
              for (final type in _requiredTerms)
                CheckRow(
                  value: _agreed.contains(type),
                  label: _termsLabel('필수', type.title),
                  trailing: _view(type),
                  onChanged: !_termsReady
                      ? null
                      : (v) => setState(() {
                          _submitError = null;
                          v ? _agreed.add(type) : _agreed.remove(type);
                        }),
                ),
              CheckRow(
                value: _over14,
                label: _termsLabel('필수', '만 14세 이상입니다.'),
                onChanged: (v) => setState(() => _over14 = v),
              ),
              CheckRow(
                value: _push,
                label: _termsLabel('선택', '마케팅 Push 알림'),
                trailing: _view(TermsType.marketing),
                onChanged: !_termsReady
                    ? null
                    : (v) => setState(() => _push = v),
              ),
              CheckRow(
                value: _sms,
                label: _termsLabel('선택', '마케팅 문자(SMS) 수신'),
                trailing: _view(TermsType.marketing),
                onChanged: !_termsReady
                    ? null
                    : (v) => setState(() => _sms = v),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppButton('회원가입', onTap: _canSubmit ? _submit : null),
          FieldNote(_submitError, error: true),
          const MemberFooter(),
        ],
      ),
    );
  }

  Widget _termsLabel(String kind, String text) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '$kind  ',
          style: TextStyle(
            color: kind == '필수' ? AppColors.error : AppColors.muted,
          ),
        ),
        TextSpan(text: text),
      ],
    ),
    style: AppText.body.copyWith(fontSize: 14),
  );

  Widget _view(TermsType type) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.link,
      minimumSize: const Size(44, 44),
      padding: EdgeInsets.zero,
    ),
    onPressed: _terms[type] == null
        ? null
        : () => showTermsSheet(context, type, shown: _terms[type]),
    child: Text('보기', semanticsLabel: '${type.title} 보기'),
  );
}

/// 회원가입 완료. 뒤로가기는 가입 화면이 아니라 홈으로 간다(NAV-10).
class SignUpDoneScreen extends StatelessWidget {
  const SignUpDoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final member = MemberScope.of(context).value;
    return ScreenFrame(
      screen: AppScreen.signUpDone,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 56, 22, 32),
        children: [
          const BrandMark(),
          const SizedBox(height: 32),
          Text(
            '회원가입이 완료되었습니다',
            textAlign: TextAlign.center,
            style: AppText.title,
          ),
          const SizedBox(height: 24),
          if (member != null)
            FormCard(
              children: [
                _row('이메일', member.email),
                _row('이름', member.name),
                _row('휴대폰번호', formatPhone(member.phone)),
              ],
            ),
          const SizedBox(height: 8),
          AppButton('홈 화면으로 이동', onTap: () => appNav.goTab(AppScreen.home)),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 96, child: Text(label, style: AppText.label)),
        Expanded(child: Text(value, style: AppText.body)),
      ],
    ),
  );
}
