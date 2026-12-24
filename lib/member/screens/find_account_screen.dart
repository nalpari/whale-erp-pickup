import 'dart:async';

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

enum FindTab {
  email('아이디 찾기'),
  password('비밀번호 찾기');

  const FindTab(this.title);
  final String title;
}

/// 아이디 / 비밀번호 찾기(F-FNDACC).
class FindAccountScreen extends StatefulWidget {
  const FindAccountScreen({super.key, this.initialTab = FindTab.email});

  final FindTab initialTab;

  @override
  State<FindAccountScreen> createState() => _FindAccountScreenState();
}

class _FindAccountScreenState extends State<FindAccountScreen> {
  late FindTab _tab = widget.initialTab;

  /// 비밀번호를 다시 정하는 중에 입력한 값이 있다(NAV-13).
  bool _dirty = false;
  bool _busy = false;

  void _setBusy(bool busy) => setState(() => _busy = busy);

  Future<void> _select(FindTab tab) async {
    if (tab == _tab) return;
    if (_dirty && !await appNav.confirmLeave()) return;
    if (!mounted) return;
    setState(() {
      _tab = tab;
      _dirty = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      screen: AppScreen.findAccount,
      dirty: _dirty,
      busy: _busy,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
        children: [
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFE9ECF2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                for (final t in FindTab.values) Expanded(child: _tabButton(t)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          switch (_tab) {
            FindTab.email => _FindEmail(onBusy: _setBusy),
            FindTab.password => _FindPassword(
              onBusy: _setBusy,
              onDirty: (dirty) {
                if (dirty != _dirty) setState(() => _dirty = dirty);
              },
            ),
          },
          const MemberFooter(),
        ],
      ),
    );
  }

  Widget _tabButton(FindTab tab) {
    final selected = tab == _tab;
    return Semantics(
      selected: selected,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: selected ? AppColors.primary : null,
          foregroundColor: selected ? Colors.white : AppColors.muted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: () => _select(tab),
        child: Text(tab.title),
      ),
    );
  }
}

/// 문자 발송 수단이 정해지기 전이라 이름 · 휴대폰번호가 맞는지만 확인한다(MBR-25).
class _FindEmail extends StatefulWidget {
  const _FindEmail({required this.onBusy});

  final ValueChanged<bool> onBusy;

  @override
  State<_FindEmail> createState() => _FindEmailState();
}

class _FindEmailState extends State<_FindEmail> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _found;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(_changed);
    _phone.addListener(_changed);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  (String, String)? _asked;

  /// 이름이나 번호를 고치면 앞에서 찾은 결과를 감춘다.
  void _changed() => setState(() {
    if (_asked != (_name.text, _phone.text)) _found = _error = null;
  });

  Future<void> _submit() async {
    final asked = (_name.text, _phone.text);
    // 기다리는 사이에 이름이나 번호를 고쳤으면 결과를 버린다.
    bool stale() => !mounted || asked != (_name.text, _phone.text);
    setState(() {
      _busy = true;
      _asked = asked;
      _found = _error = null;
    });
    widget.onBusy(true);
    try {
      final found = await MemberScope.read(context).api
          .findEmail(name: _name.text.trim(), phone: _phone.text);
      if (!stale()) setState(() => _found = found);
    } on MemberError catch (e) {
      if (!stale()) setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        widget.onBusy(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FormCard(
        children: [
          const FieldLabel('이름', required: true),
          AppField(controller: _name, hint: '이름', semanticLabel: '이름'),
          const SizedBox(height: 18),
          const FieldLabel('휴대폰번호', required: true),
          AppField(
            controller: _phone,
            error: phoneError(_phone.text) != null,
            hint: '- 제외하고 입력',
            semanticLabel: '휴대폰번호',
            digitsOnly: true,
            maxLength: 11,
          ),
          FieldNote(phoneError(_phone.text), error: true),
        ],
      ),
      AppButton(
        '아이디 찾기',
        onTap: !_busy && _name.text.trim().isNotEmpty && isPhone(_phone.text)
            ? _submit
            : null,
      ),
      FieldNote(_error, error: true),
      if (_found != null) ...[
        const SizedBox(height: 16),
        FormCard(
          children: [
            const FieldLabel('찾은 아이디'),
            Semantics(
              liveRegion: true,
              child: Text(_found!, style: AppText.body),
            ),
          ],
        ),
      ],
    ],
  );
}

class _FindPassword extends StatefulWidget {
  const _FindPassword({required this.onBusy, required this.onDirty});

  final ValueChanged<bool> onBusy;

  final ValueChanged<bool> onDirty;

  @override
  State<_FindPassword> createState() => _FindPasswordState();
}

class _FindPasswordState extends State<_FindPassword> {
  static const _codeLife = Duration(minutes: 10);

  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  String? _sentTo;
  String _lastEmail = '';
  DateTime? _expiresAt;

  /// 받은 인증번호를 더 쓸 수 없는 이유. 다시 발송하면 없어진다.
  MemberError _ended = MemberError.codeExpired;
  Timer? _timer;
  bool _verified = false;
  bool _busy = false;
  String? _emailError;
  String? _codeError;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    for (final c in [_email, _code, _password, _confirm]) {
      c.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_email, _code, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  /// 인증번호를 보낸 이메일이 그대로인지. 고쳤다가 되돌리면 받은 번호를 계속 쓸 수 있다.
  bool get _sent => _sentTo != null && _sentTo == _email.text.trim();

  /// 이메일을 고치면 다시 인증하고 새 비밀번호도 다시 입력한다.
  void _changed() {
    final email = _email.text.trim();
    if (email != _lastEmail) {
      _lastEmail = email;
      _verified = false;
      _emailError = _codeError = _submitError = null;
      _password.clear();
      _confirm.clear();
    }
    setState(() {});
    widget.onDirty(
      [_email, _code, _password, _confirm].any((c) => c.text.isNotEmpty),
    );
  }

  /// 만료됐거나 5회 틀린 인증번호는 더 입력할 수 없다.
  void _endCode(MemberError e) {
    if (e != MemberError.codeExpired && e != MemberError.codeLocked) return;
    _timer?.cancel();
    _expiresAt = null;
    _ended = e;
    _verified = false;
  }

  Duration get _left {
    final left = _expiresAt?.difference(DateTime.now()) ?? Duration.zero;
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> _run(
    Future<void> Function(MemberApi api) work,
    void Function(MemberError e) onError,
  ) async {
    if (_busy) return;
    final asked = (_email.text, _code.text);
    setState(() {
      _busy = true;
      _emailError = _codeError = _submitError = null;
    });
    widget.onBusy(true);
    try {
      await work(MemberScope.read(context).api);
    } on MemberError catch (e) {
      // 기다리는 사이에 고친 입력에는 앞 요청의 오류를 보이지 않는다.
      if (mounted && asked == (_email.text, _code.text)) {
        setState(() => onError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        widget.onBusy(false);
      }
    }
  }

  Future<void> _send() => _run((api) async {
    final email = _email.text.trim();
    await api.sendResetCode(email);
    if (!mounted || email != _email.text.trim()) return;
    _code.clear();
    _timer?.cancel();
    setState(() {
      _sentTo = email;
      _verified = false;
      _expiresAt = DateTime.now().add(_codeLife);
      _ended = MemberError.codeExpired;
    });
    // 앱이 뒤로 갔다 와도 맞도록 끝나는 시각에서 남은 시간을 센다.
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left == Duration.zero) timer.cancel();
      setState(() {});
    });
  }, (e) => _emailError = e.message);

  Future<void> _verify() => _run(
    (api) async {
      final code = _code.text;
      await api.verifyResetCode(_sentTo!, code);
      // 확인하는 사이에 이메일이나 인증번호를 고쳤으면 결과를 버린다.
      if (!mounted || !_sent || code != _code.text) return;
      setState(() => _verified = true);
    },
    (e) {
      _endCode(e);
      _codeError = e.message;
    },
  );

  Future<void> _submit() => _run(
    (api) async {
      final session = MemberScope.read(context);
      final member = await api.resetPassword(
        _sentTo!,
        _code.text,
        _password.text,
      );
      _timer?.cancel();
      await appNav.alert('비밀번호가 변경되었습니다.', ok: '홈화면으로 이동');
      session.value = member;
      appNav.goTab(AppScreen.home);
    },
    (e) {
      // 새 비밀번호를 입력하는 사이에 인증번호가 만료된 경우다.
      _endCode(e);
      // 다른 기기에서 다시 받아 앞 번호가 맞지 않게 됐으면 번호를 다시 입력한다.
      if (e == MemberError.codeMismatch) _verified = false;
      _submitError = e.message;
    },
  );

  @override
  Widget build(BuildContext context) {
    final match = _confirm.text.isNotEmpty && _confirm.text == _password.text;
    final expired = _sent && !_verified && _left == Duration.zero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormCard(
          children: [
            const FieldLabel('이메일(아이디)', required: true),
            AppField(
              controller: _email,
              hint: '가입 시 이메일 입력',
              semanticLabel: '이메일',
              keyboard: TextInputType.emailAddress,
              error: _emailError != null,
            ),
            const SizedBox(height: 8),
            AppButton(
              !_sent ? '인증번호 발송' : '인증번호 재발송',
              onTap: !_busy && isEmail(_email.text.trim()) ? _send : null,
            ),
            FieldNote(
              _emailError ??
                  (!_sent
                      ? null
                      : '가입한 이메일이면 인증번호가 발송됩니다. 10분 안에 비밀번호 변경까지 마쳐야 합니다.'),
              error: _emailError != null,
            ),
            const SizedBox(height: 18),
            const FieldLabel('인증번호', required: true),
            AppField(
              controller: _code,
              enabled: _sent && !_verified && !expired,
              hint: '6자리 입력',
              semanticLabel: '인증번호',
              digitsOnly: true,
              maxLength: 6,
              error: _codeError != null,
              autofill: const [AutofillHints.oneTimeCode],
              trailing: !_sent || _verified
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: Text(
                        '${_left.inMinutes}:${(_left.inSeconds % 60).toString().padLeft(2, '0')}',
                        style: AppText.body.copyWith(color: AppColors.error),
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            AppButton(
              _verified ? '인증 완료' : '확인',
              onTap:
                  !_busy &&
                      _sent &&
                      !_verified &&
                      !expired &&
                      _code.text.length == 6
                  ? _verify
                  : null,
            ),
            FieldNote(
              _codeError ?? (expired ? _ended.message : null),
              error: true,
            ),
            const SizedBox(height: 18),
            const FieldLabel('새 비밀번호', required: true),
            AppField(
              controller: _password,
              error: passwordError(_password.text) != null,
              enabled: _verified,
              hint: '영문+숫자+특수문자 8~20자',
              semanticLabel: '새 비밀번호',
              password: true,
              autofill: const [AutofillHints.newPassword],
            ),
            FieldNote(passwordError(_password.text), error: true),
            const SizedBox(height: 18),
            const FieldLabel('비밀번호 확인', required: true),
            AppField(
              controller: _confirm,
              error: confirmError(_confirm.text, _password.text) != null,
              enabled: _verified,
              hint: '비밀번호 재입력',
              semanticLabel: '비밀번호 확인',
              password: true,
            ),
            FieldNote(confirmError(_confirm.text, _password.text), error: true),
            FieldNote(match ? '비밀번호 확인 일치 ✓' : null),
          ],
        ),
        AppButton(
          '변경',
          onTap: !_busy && _verified && isPassword(_password.text) && match
              ? _submit
              : null,
        ),
        FieldNote(_submitError, error: true),
      ],
    );
  }
}
