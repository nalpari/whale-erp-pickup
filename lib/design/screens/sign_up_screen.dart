import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/input_box.dart';
import '../../widgets/input_text.dart';
import '../../widgets/select_options.dart';
import '../../widgets/top_nav.dart';
import '../../widgets/white_card.dart';
import 'sign_up_done_screen.dart';

/// 약관(MBR-47). (글자, 필수, 「보기」 있음).
const _terms = [
  ('서비스 이용약관', true, true),
  ('개인정보 수집·이용', true, true),
  ('개인정보 제3자 제공', true, true),
  ('만 14세 이상', true, false),
  ('마케팅 Push 알림', false, true),
  ('마케팅 문자(SMS) 수신', false, true),
];

/// 이미 가입한 이메일의 예시. 서버가 없어 화면 안에서만 비교한다.
const _usedEmail = 'haeun.lee@gmail.com';

final _emailRule = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

/// 영문 · 숫자 · 특수문자를 모두 포함한 8~20자(MBR-14).
final _passwordRule = RegExp(
  r'^(?=.*[A-Za-z])(?=.*[0-9])(?=.*[!-/:-@\[-`{-~])[!-~]{8,20}$',
);

enum _EmailCheck { none, usable, used }

/// 회원가입. 모양은 시안(Figma 4:879), 내용과 동작은 명세(F-SIGNUP · PL-MEMBER)를 따른다.
/// 참고용이라 실제 가입과 약관 보기는 없고, [회원가입] 은 완료 시안으로 이어진다.
class SignUpSampleScreen extends StatefulWidget {
  const SignUpSampleScreen({super.key});

  @override
  State<SignUpSampleScreen> createState() => _SignUpSampleScreenState();
}

class _SignUpSampleScreenState extends State<SignUpSampleScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _passwordFocus = FocusNode();

  var _check = _EmailCheck.none;
  final _agreed = List.filled(_terms.length, false);

  bool get _open => _check == _EmailCheck.usable;
  bool get _same =>
      _password.text.isNotEmpty && _password.text == _confirm.text;
  bool get _ready =>
      _open &&
      _same &&
      _passwordRule.hasMatch(_password.text) &&
      _name.text.trim().isNotEmpty &&
      _phone.text.trim().isNotEmpty &&
      [
        for (final (i, (_, required, _)) in _terms.indexed)
          if (required) _agreed[i],
      ].every((v) => v);

  @override
  void initState() {
    super.initState();
    // 비밀번호 일치 표시와 [회원가입] 이 입력한 값에 따라 바뀐다.
    for (final c in [_password, _confirm, _name, _phone]) {
      c.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final c in [_email, _password, _confirm, _name, _phone]) {
      c.dispose();
    }
    _passwordFocus.dispose();
    super.dispose();
  }

  void _checkEmail() => setState(
    () => _check = _email.text.trim().toLowerCase() == _usedEmail
        ? _EmailCheck.used
        : _EmailCheck.usable,
  );

  /// 완료 화면으로 바꿔 열어 뒤로 가도 입력 화면으로 돌아오지 않는다(NAV-10).
  void _done() => appNav.replace(
    AppScreen.search,
    args: BackScope(
      screen: AppScreen.search,
      child: SignUpDoneSampleScreen(
        email: _email.text.trim(),
        name: _name.text.trim(),
        phone: _phone.text.trim(),
      ),
    ),
  );

  static void _none() {}

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Material(
      color: AppColors.page,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        // 빈 곳을 누르면 키보드를 내린다.
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Column(
          children: [
            ColoredBox(
              color: Colors.white,
              child: SafeArea(
                bottom: false,
                child: TopNav(title: '회원가입', onBack: appNav.back),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    22,
                    22,
                    22,
                    22 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: AutofillGroup(child: _form()),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _form() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _emailCard(),
      const SizedBox(height: 8),
      _passwordCard(),
      const SizedBox(height: 8),
      _personCard(),
      const SizedBox(height: 8),
      _termsCard(),
      const SizedBox(height: 20),
      AppButton.look('회원가입', ButtonLook.active, onTap: _ready ? _done : null),
      const SizedBox(height: 20),
      const AppFooter(
        links: [
          ('회사정보', _none),
          ('이용약관', _none),
          ('이용안내', _none),
          ('개인정보처리방침', _none),
        ],
      ),
    ],
  );

  static const _usedText = '이미 사용 중인 이메일입니다.';

  Widget _emailCard() => WhiteCard(
    children: [
      InputBox(
        label: '이메일',
        showLabel: true,
        required: true,
        error: _check == _EmailCheck.used ? _usedText : null,
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        // 확인하기 전에는 다음 칸이 꺼져 있어 키보드를 내린다.
        inputAction: _open ? TextInputAction.next : TextInputAction.done,
        nextFocus: _open ? _passwordFocus : null,
        autofillHints: const [AutofillHints.newUsername, AutofillHints.email],
        // 고치면 다시 확인해야 한다.
        onChanged: (_) => setState(() => _check = _EmailCheck.none),
      ),
      const SizedBox(height: 8),
      AppButton.look(
        '중복확인',
        ButtonLook.gray,
        onTap: _emailRule.hasMatch(_email.text.trim()) ? _checkEmail : null,
      ),
      const SizedBox(height: 12),
      InputNote(
        switch (_check) {
          _EmailCheck.none => '아이디로 사용할 이메일이에요. 중복확인을 마쳐야 다음 칸을 입력할 수 있어요.',
          _EmailCheck.usable => '사용가능한 이메일입니다.',
          _EmailCheck.used => _usedText,
        },
        error: _check == _EmailCheck.used,
        success: _open,
      ),
    ],
  );

  Widget _passwordCard() => WhiteCard(
    children: [
      InputBox(
        label: '비밀번호',
        showLabel: true,
        required: true,
        hint: '영문+숫자+특수문자 8~20자',
        enabled: _open,
        controller: _password,
        focusNode: _passwordFocus,
        password: true,
        inputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.newPassword],
      ),
      const SizedBox(height: 16),
      InputBox(
        label: '비밀번호 확인',
        showLabel: true,
        required: true,
        hint: '영문+숫자+특수문자 8~20자',
        enabled: _open,
        controller: _confirm,
        password: true,
        inputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.newPassword],
      ),
      if (_same) ...[
        const SizedBox(height: 12),
        const InputNote('비밀번호 확인 일치 ✓', success: true),
      ],
    ],
  );

  // 본인인증은 업체를 정한 뒤 붙인다(MBR-10 · 12). 그 전에는 직접 입력한다.
  Widget _personCard() => WhiteCard(
    children: [
      InputBox(
        label: '이름',
        showLabel: true,
        required: true,
        enabled: _open,
        controller: _name,
        keyboardType: TextInputType.name,
        inputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.name],
      ),
      const SizedBox(height: 16),
      InputBox(
        label: '휴대폰번호',
        showLabel: true,
        required: true,
        enabled: _open,
        controller: _phone,
        keyboardType: TextInputType.phone,
        inputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.telephoneNumber],
      ),
    ],
  );

  // 체크 줄은 누르는 칸(44)이 보이는 줄(28)보다 위아래로 8 크다. 시안의 간격에서 8 을 뺀다.
  Widget _termsCard() => WhiteCard(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32 - 8),
    children: [
      const InputTitle('약관 동의', required: true),
      const SizedBox(height: 8 + 4),
      CheckOption(
        '전체 동의',
        strong: true,
        value: !_agreed.contains(false),
        onChanged: (v) =>
            setState(() => _agreed.fillRange(0, _agreed.length, v)),
      ),
      const SizedBox(height: 4),
      const SizedBox(height: 1, child: ColoredBox(color: AppColors.stepLine)),
      const SizedBox(height: 8),
      for (final (i, (label, required, view)) in _terms.indexed)
        CheckOption(
          label,
          required: required,
          value: _agreed[i],
          onChanged: (v) => setState(() => _agreed[i] = v),
          onView: view ? _none : null,
        ),
    ],
  );
}
