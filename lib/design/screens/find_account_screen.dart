import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../navigation/app_nav.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/input_box.dart';
import '../../widgets/input_text.dart';
import '../../widgets/motion.dart';
import '../../widgets/segment_tab.dart';
import '../../widgets/top_nav.dart';
import '../../widgets/white_card.dart';
import '../account_rules.dart';

enum FindTab { id, password }

/// 서버가 없어 화면 안에서만 비교하는 예시 값.
const _member = (name: '홍길동', phone: '01012345678');
const _foundEmail = 'kj***@naver.com';
const _smsCode = '5678';
const _emailCode = '567890';

final _phoneRule = RegExp(r'^01[0-9]{8,9}$');

/// 아이디 · 비밀번호 찾기. 모양은 시안(Figma 2093:2594 · 2105:4306), 동작과 문구는
/// 명세(F-FNDACC · PL-MEMBER)를 따른다. 참고용이라 실제 발송과 변경은 없다.
class FindAccountSampleScreen extends StatefulWidget {
  const FindAccountSampleScreen({super.key, required this.tab});

  /// 처음에 열리는 탭.
  final FindTab tab;

  @override
  State<FindAccountSampleScreen> createState() =>
      _FindAccountSampleScreenState();
}

class _FindAccountSampleScreenState extends State<FindAccountSampleScreen> {
  late var _tab = widget.tab;

  static void _none() {}

  void _select(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = FindTab.values[index]);
  }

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
                child: TopNav(title: '아이디 비밀번호 찾기', onBack: appNav.back),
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
                    AppSpace.edge,
                    22,
                    AppSpace.edge,
                    22 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: _body(),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _body() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SegmentTab(
        labels: const ['아이디 찾기', '비밀번호 찾기'],
        index: _tab.index,
        onChanged: _select,
      ),
      const SizedBox(height: 20),
      // 보이지 않는 탭도 유지해 입력한 값과 남은 시간이 이어진다.
      for (final (tab, form) in const [
        (FindTab.id, _FindIdForm()),
        (FindTab.password, _FindPasswordForm()),
      ])
        Visibility(
          key: ValueKey(tab),
          visible: tab == _tab,
          maintainState: true,
          child: AutofillGroup(
            onDisposeAction:
                AutofillContextAction.cancel, // 시안이라 휴대폰에 로그인 정보를 저장하지 않는다.
            child: form,
          ),
        ),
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
}

/// 인증번호 발송 · 남은 시간 · 확인. 두 탭이 함께 쓴다.
class _CodeCheck extends ChangeNotifier {
  _CodeCheck({required this.answer, required this.limit});

  final String answer;
  final Duration limit;
  final input = TextEditingController();
  Timer? _timer;

  /// 남은 시간. 보내기 전과 인증을 마친 뒤에는 null 이다.
  Duration? left;
  bool wrong = false;
  bool verified = false;

  bool get waiting => (left ?? Duration.zero) > Duration.zero;
  bool get canConfirm => waiting && input.text.length == answer.length;

  /// 처음 상태로 되돌린다. 받는 곳을 고치면 다시 인증해야 한다.
  void reset() {
    _timer?.cancel();
    input.clear();
    left = null;
    wrong = verified = false;
    notifyListeners();
  }

  void send() {
    reset();
    left = limit;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      left = left! - const Duration(seconds: 1);
      if (!waiting) {
        timer.cancel();
        wrong = false;
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void edit() {
    wrong = false;
    notifyListeners();
  }

  void confirm() {
    verified = input.text == answer;
    wrong = !verified;
    if (verified) {
      _timer?.cancel();
      left = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    input.dispose();
    super.dispose();
  }
}

/// [인증번호 발송] 부터 인증번호 오류 문구까지.
class _CodeSection extends StatelessWidget {
  const _CodeSection(this.code, {required this.canSend});

  final _CodeCheck code;

  /// 받는 곳을 올바르게 입력했는지.
  final bool canSend;

  static const _wrongText = '인증번호가 일치하지 않습니다.';

  void _confirm() {
    FocusManager.instance.primaryFocus?.unfocus();
    code.confirm();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppButton.look(
        '인증번호 발송',
        ButtonLook.gray,
        onTap: canSend && !code.verified ? code.send : null,
      ),
      const SizedBox(height: 16),
      InputBox(
        label: '인증번호',
        showLabel: true,
        required: true,
        error: code.wrong ? _wrongText : null,
        timeLeft: code.left,
        enabled: code.waiting,
        controller: code.input,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(code.answer.length),
        ],
        inputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.oneTimeCode],
        onChanged: (_) => code.edit(),
      ),
      const SizedBox(height: 8),
      AppButton.look(
        '확인',
        ButtonLook.gray,
        onTap: code.canConfirm ? _confirm : null,
      ),
      if (code.wrong) ...[
        const SizedBox(height: 12),
        const InputNote(_wrongText, error: true),
      ],
    ],
  );
}

/// 버튼 아래에 새로 나타난 결과가 화면 밖이면 보이는 곳까지 스크롤한다.
void _reveal(GlobalKey key) =>
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = key.currentContext;
      if (context == null) return;
      Scrollable.ensureVisible(
        context,
        duration: AppMotion.move(context, AppMotion.toggle),
        curve: AppMotion.curve,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });

class _FindIdForm extends StatefulWidget {
  const _FindIdForm();

  @override
  State<_FindIdForm> createState() => _FindIdFormState();
}

class _FindIdFormState extends State<_FindIdForm> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _code = _CodeCheck(answer: _smsCode, limit: const Duration(minutes: 3));
  final _resultKey = GlobalKey();

  /// 맞는 회원이 있는지. 아직 찾지 않았으면 null 이다.
  bool? _found;

  bool get _named => _name.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _code.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _find() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(
      () => _found =
          _name.text.trim() == _member.name && _phone.text == _member.phone,
    );
    _reveal(_resultKey);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      WhiteCard(
        children: [
          InputBox(
            label: '이름',
            showLabel: true,
            required: true,
            controller: _name,
            keyboardType: TextInputType.name,
            inputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            onChanged: (_) => setState(() => _found = null),
          ),
          const SizedBox(height: 16),
          InputBox(
            label: '휴대폰번호',
            showLabel: true,
            required: true,
            controller: _phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(11),
            ],
            inputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            onChanged: (_) {
              _found = null;
              _code.reset();
            },
          ),
          const SizedBox(height: 8),
          _CodeSection(
            _code,
            canSend: _named && _phoneRule.hasMatch(_phone.text),
          ),
        ],
      ),
      const SizedBox(height: 20),
      AppButton.look(
        '아이디 찾기',
        ButtonLook.active,
        onTap: _named && _code.verified ? _find : null,
      ),
      if (_found == false) ...[
        const SizedBox(height: 12),
        InputNote('일치하는 회원정보가 없습니다.', key: _resultKey, error: true),
      ],
      if (_found == true) ...[
        const SizedBox(height: 20),
        // 결과가 나타나면 낭독기가 바로 읽는다.
        Semantics(
          key: _resultKey,
          container: true,
          liveRegion: true,
          label: '찾은 아이디, $_foundEmail',
          excludeSemantics: true,
          child: const WhiteCard(children: [_FoundId()]),
        ),
      ],
    ],
  );
}

class _FoundId extends StatefulWidget {
  const _FoundId();

  @override
  State<_FoundId> createState() => _FoundIdState();
}

class _FoundIdState extends State<_FoundId> {
  final _email = TextEditingController(text: _foundEmail);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InputBox(
    label: '찾은 아이디',
    showLabel: true,
    readOnly: true,
    controller: _email,
  );
}

class _FindPasswordForm extends StatefulWidget {
  const _FindPasswordForm();

  @override
  State<_FindPasswordForm> createState() => _FindPasswordFormState();
}

class _FindPasswordFormState extends State<_FindPasswordForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _code = _CodeCheck(
    answer: _emailCode,
    limit: const Duration(minutes: 10),
  );
  final _doneKey = GlobalKey();
  bool _changed = false;

  /// 인증을 마쳐야 새 비밀번호를 입력한다. 변경한 뒤에는 다시 인증해야 한다.
  bool get _open => _code.verified && !_changed;
  bool get _same =>
      _password.text.isNotEmpty && _password.text == _confirm.text;

  @override
  void initState() {
    super.initState();
    for (final v in <Listenable>[_password, _confirm, _code]) {
      v.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final v in <ChangeNotifier>[_email, _password, _confirm, _code]) {
      v.dispose();
    }
    super.dispose();
  }

  void _change() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _changed = true);
    _reveal(_doneKey);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      WhiteCard(
        children: [
          InputBox(
            label: '이메일 (아이디)',
            showLabel: true,
            required: true,
            hint: '가입 시 이메일 입력',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            inputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.username, AutofillHints.email],
            onChanged: (_) {
              _changed = false;
              _code.reset();
            },
          ),
          const SizedBox(height: 8),
          // 가입하지 않은 이메일도 똑같이 안내한다(MBR-27).
          _CodeSection(_code, canSend: emailRule.hasMatch(_email.text.trim())),
          const SizedBox(height: 16),
          _newPassword('새 비밀번호', passwordGuide, _password),
          const SizedBox(height: 16),
          _newPassword('비밀번호 확인', passwordAgain, _confirm, last: true),
          if (_open && _same) ...[
            const SizedBox(height: 12),
            const InputNote(passwordSame, success: true),
          ],
        ],
      ),
      const SizedBox(height: 20),
      AppButton.look(
        '변경',
        ButtonLook.active,
        onTap: _open && _same && passwordRule.hasMatch(_password.text)
            ? _change
            : null,
      ),
      if (_changed) ...[
        const SizedBox(height: 12),
        InputNote('비밀번호가 변경되었습니다.', key: _doneKey, success: true),
      ],
    ],
  );

  Widget _newPassword(
    String label,
    String hint,
    TextEditingController controller, {
    bool last = false,
  }) => InputBox(
    label: label,
    showLabel: true,
    required: true,
    hint: hint,
    enabled: _open,
    controller: controller,
    password: true,
    inputAction: last ? TextInputAction.done : TextInputAction.next,
    autofillHints: const [AutofillHints.newPassword],
  );
}
