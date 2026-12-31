import 'member_api.dart';
import 'member_rules.dart';
import 'terms_draft.dart';

/// 로컬 확인용. 서버 주소 없이 실행할 때 쓰고, 앱을 끄면 모두 초기화된다.
/// 실제 메일 · 문자는 발송하지 않는다.
class DemoMemberApi implements MemberApi {
  DemoMemberApi({DateTime Function()? now}) : _now = now ?? DateTime.now;

  /// 로컬 확인용 계정과 인증번호.
  static const demoEmail = 'demo@whale.test';
  static const demoPassword = 'demo1234!';
  static const demoCode = '123456';

  final DateTime Function() _now;

  @override
  void Function()? onSignedOut;

  final _accounts = <String, _Account>{
    demoEmail: _Account(
      const Member(email: demoEmail, name: '김지영', phone: '01012342560'),
      demoPassword,
    ),
  };
  _Account? _current;

  final _login = _Lock(MemberError.loginLocked);
  final _find = _Lock(MemberError.findLocked);
  final _codes = <String, _Code>{};

  /// 시험에서 진행 중인 주문이 있는 상태를 만든다.
  bool hasOrderInProgress = false;

  @override
  Future<Member?> restore() async => null;

  /// 로컬 확인용이라 서버 호출에는 비회원으로 부른다.
  @override
  Future<String?> accessToken({String? expired}) async => null;

  @override
  Future<Member> login(
    String email,
    String password, {
    required bool keep,
  }) async {
    _login.check(_now());
    final account = _accounts[email];
    if (account == null || account.password != password) {
      _login.fail(_now());
      throw MemberError.loginFailed;
    }
    _login.reset();
    _current = account;
    return account.member;
  }

  @override
  Future<void> logout() async => _current = null;

  @override
  Future<bool> isEmailAvailable(String email) async =>
      !_accounts.containsKey(email);

  @override
  Future<Member> signUp(SignUpInput input) async {
    if (_accounts.containsKey(input.email)) throw MemberError.emailTaken;
    if (input.termsVersions.values.any(
      (v) => v != DemoMemberApi.termsVersion,
    )) {
      throw MemberError.termsChanged;
    }
    final account = _Account(
      Member(email: input.email, name: input.name, phone: input.phone),
      input.password,
    );
    account.consents[Consent.marketingPush] = input.marketingPush;
    account.consents[Consent.marketingSms] = input.marketingSms;
    _accounts[input.email] = account;
    _current = account;
    return account.member;
  }

  @override
  Future<String> findEmail({
    required String name,
    required String phone,
  }) async {
    _find.check(_now());
    for (final a in _accounts.values) {
      if (a.member.name == name && a.member.phone == phone) {
        _find.reset();
        return maskEmail(a.member.email);
      }
    }
    _find.fail(_now());
    throw MemberError.memberNotFound;
  }

  @override
  Future<void> sendResetCode(String email) async {
    final now = _now();
    final sent = _codes[email]?.sentAt ?? const <DateTime>[];
    if (sent.isNotEmpty &&
        now.difference(sent.last) < const Duration(minutes: 1)) {
      throw MemberError.codeTooSoon;
    }
    final today = sent
        .where((t) => now.difference(t) < const Duration(days: 1))
        .toList();
    if (today.length >= 10) throw MemberError.codeDailyLimit;
    _codes[email] = _Code([...today, now]);
  }

  @override
  Future<void> verifyResetCode(String email, String code) async {
    final saved = _codes[email];
    if (saved != null && saved.failed >= 5) throw MemberError.codeLocked;
    if (saved == null ||
        saved.used ||
        _now().difference(saved.sentAt.last) > const Duration(minutes: 10)) {
      throw MemberError.codeExpired;
    }
    if (code != demoCode || !_accounts.containsKey(email)) {
      throw ++saved.failed >= 5
          ? MemberError.codeLocked
          : MemberError.codeMismatch;
    }
  }

  @override
  Future<Member> resetPassword(
    String email,
    String code,
    String password,
  ) async {
    await verifyResetCode(email, code);
    // 발송 횟수 제한이 이어지도록 이력은 유지한다.
    _codes[email]!.used = true;
    final account = _accounts[email]!..password = password;
    _login.reset();
    _current = account;
    return account.member;
  }

  @override
  Future<void> checkPassword(String password) async {
    if (_current!.password != password) throw MemberError.passwordMismatch;
  }

  @override
  Future<void> changePassword(String current, String next) async {
    await checkPassword(current);
    _current!.password = next;
  }

  @override
  Future<void> withdraw({
    required Set<WithdrawReason> reasons,
    required String comment,
  }) async {
    if (hasOrderInProgress) throw MemberError.orderInProgress;
    final email = _current!.member.email;
    _accounts.remove(email);
    _codes[email]?.used = true;
    _current = null;
  }

  static const termsVersion = 'demo-1';

  @override
  Future<Terms> terms(TermsType type) async => Terms(
    type: type,
    version: DemoMemberApi.termsVersion,
    body: termsDraft[type]!,
  );

  @override
  Future<Map<Consent, bool>> consents() async => {..._current!.consents};

  @override
  Future<({bool agreed, DateTime? changedAt, String? version})>
  locationConsent() async => _current!.location;

  @override
  Future<DateTime> saveConsent(
    Consent consent,
    bool agreed, {
    String? termsVersion,
  }) async {
    final at = _now();
    _current!.consents[consent] = agreed;
    if (consent == Consent.location) {
      _current!.location = (
        agreed: agreed,
        changedAt: at,
        version: agreed ? termsVersion : null,
      );
    }
    return at;
  }
}

class _Account {
  _Account(this.member, this.password);

  final Member member;
  String password;
  final consents = {for (final c in Consent.values) c: false};
  ({bool agreed, DateTime? changedAt, String? version}) location = (
    agreed: false,
    changedAt: null,
    version: null,
  );
}

class _Code {
  _Code(this.sentAt);

  final List<DateTime> sentAt;
  int failed = 0;
  bool used = false;
}

/// 연속 5회 틀리면 5분 동안 막는다(MBR-21 · MBR-25).
class _Lock {
  _Lock(this.error);

  final MemberError error;
  int _failed = 0;
  DateTime? _until;

  void check(DateTime now) {
    final until = _until;
    if (until == null) return;
    if (now.isBefore(until)) throw error;
    reset();
  }

  void fail(DateTime now) {
    if (++_failed < 5) return;
    _until = now.add(const Duration(minutes: 5));
    throw error;
  }

  void reset() {
    _failed = 0;
    _until = null;
  }
}
