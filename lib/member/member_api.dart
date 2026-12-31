/// 회원 서버 호출의 틀. 실제 구현은 `HttpMemberApi`, 로컬 확인용은 `DemoMemberApi` 다.
library;

class Member {
  const Member({required this.email, required this.name, required this.phone});

  final String email;
  final String name;
  final String phone;
}

/// 약관 종류. [requiredAtSignUp] 이 null 이면 가입할 때 받지 않는다(MBR-46 · 47 · 48).
enum TermsType {
  service('서비스 이용약관', requiredAtSignUp: true),
  privacyConsent('개인정보 수집·이용', requiredAtSignUp: true, inPolicyList: false),
  thirdParty('개인정보 제3자 제공', requiredAtSignUp: true, inPolicyList: false),
  privacyPolicy('개인정보 처리방침'),
  location('위치기반서비스 이용약관'),
  finance('전자금융거래 이용약관'),
  marketing('마케팅 정보 수신 동의'),
  openSource('오픈소스 라이선스');

  const TermsType(
    this.title, {
    this.requiredAtSignUp = false,
    this.inPolicyList = true,
  });

  final String title;
  final bool requiredAtSignUp;
  final bool inPolicyList;
}

class Terms {
  const Terms({required this.type, required this.version, required this.body});

  final TermsType type;
  final String version;
  final String body;
}

enum Consent {
  marketingPush('마케팅 Push 알림 동의'),
  marketingSms('마케팅 문자(SMS) 수신 동의'),
  location('위치기반서비스 이용동의');

  const Consent(this.title);
  final String title;
}

class SignUpInput {
  const SignUpInput({
    required this.email,
    required this.password,
    required this.name,
    required this.phone,
    required this.termsVersions,
    required this.marketingPush,
    required this.marketingSms,
  });

  final String email;
  final String password;
  final String name;
  final String phone;

  /// 화면에 보인 약관 버전. 서버가 지금 버전과 대조한다(MBR-47).
  final Map<TermsType, String> termsVersions;
  final bool marketingPush;
  final bool marketingSms;
}

/// 서버가 거절한 이유와 화면 문구.
enum MemberError implements Exception {
  loginFailed('이메일 또는 비밀번호가 일치하지 않습니다.'),
  loginLocked('로그인을 5회 실패해 5분 동안 로그인할 수 없습니다.'),
  emailTaken('이미 사용 중인 이메일입니다.'),
  termsChanged('약관이 변경되었습니다. 변경된 약관에 다시 동의해야 합니다.'),
  memberNotFound('일치하는 회원정보가 없습니다.'),
  findLocked('5회 일치하지 않아 5분 동안 아이디를 찾을 수 없습니다.'),
  codeMismatch('인증번호가 일치하지 않습니다.'),
  codeExpired('인증번호 유효 시간이 지났습니다. 인증번호를 다시 발송해야 합니다.'),
  codeLocked('인증번호가 5회 일치하지 않았습니다. 인증번호를 다시 발송해야 합니다.'),
  codeTooSoon('인증번호는 1분 뒤에 다시 발송할 수 있습니다.'),
  codeDailyLimit('인증번호는 하루 10회까지 발송할 수 있습니다.'),
  passwordMismatch('일치하지 않습니다.'),
  orderInProgress('진행 중인 주문이나 환불이 있어 탈퇴할 수 없습니다.'),
  invalidInput('입력한 내용을 다시 확인해 주세요.'),
  tooManyRequests('요청이 많습니다. 잠시 뒤에 다시 시도해 주세요.'),
  signedOut('로그인이 만료되었습니다. 다시 로그인해 주세요.'),
  network('네트워크에 연결할 수 없습니다. 연결 상태를 확인해 주세요.'),
  server('일시적인 오류가 발생했습니다. 잠시 뒤에 다시 시도해 주세요.');

  const MemberError(this.message);
  final String message;
}

/// 탈퇴 이유. [code] 는 서버 값이다.
enum WithdrawReason {
  storeShortage('이용할 수 있는 점포 부족', 'STORE_SHORTAGE'),
  appInconvenient('앱 사용이 불편하거나 어려움', 'APP_INCONVENIENT'),
  otherService('유사한 타 서비스 이용', 'OTHER_SERVICE'),
  rejoin('개인정보 변경으로 인한 재가입', 'REJOIN');

  const WithdrawReason(this.title, this.code);
  final String title;
  final String code;
}

abstract interface class MemberApi {
  /// 서버가 접속을 끝냈을 때 부른다. 부르고 나서 [MemberError.signedOut] 을 던진다.
  void Function()? onSignedOut;

  /// 저장된 로그인이 유효하면 회원을, 아니면 null 을 준다(MBR-20).
  Future<Member?> restore();

  /// 점포 · 찜 같은 다른 서버 호출에 실을 액세스 토큰. 비회원이거나 접속이 끝났으면 null.
  /// [expired] 를 주면 서버가 그 토큰을 거절한 것이라 갱신한다(다른 요청이 이미 갱신했으면 그 토큰을 준다).
  Future<String?> accessToken({String? expired});
  Future<Member> login(String email, String password, {required bool keep});
  Future<void> logout();

  Future<bool> isEmailAvailable(String email);
  Future<Member> signUp(SignUpInput input);

  /// 가린 이메일을 준다. 원래 이메일은 앱에 보내지 않는다.
  Future<String> findEmail({required String name, required String phone});

  /// 가입하지 않은 이메일이어도 똑같이 성공으로 답한다(MBR-27).
  Future<void> sendResetCode(String email);
  Future<void> verifyResetCode(String email, String code);
  Future<Member> resetPassword(String email, String code, String password);

  Future<void> checkPassword(String password);
  Future<void> changePassword(String current, String next);
  Future<void> withdraw({
    required Set<WithdrawReason> reasons,
    required String comment,
  });

  Future<Terms> terms(TermsType type);
  Future<Map<Consent, bool>> consents();

  /// [changedAt] 이 null 이면 동의도 철회도 한 적이 없다. [version] 은 동의한 약관 버전이다.
  Future<({bool agreed, DateTime? changedAt, String? version})>
  locationConsent();

  /// 저장한 시각을 준다(MBR-44). 동의할 때는 화면에 보인 약관 버전을 함께 보낸다(MBR-47).
  Future<DateTime> saveConsent(
    Consent consent,
    bool agreed, {
    String? termsVersion,
  });
}
