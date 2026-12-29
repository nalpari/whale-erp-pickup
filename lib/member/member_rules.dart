/// 회원 입력 규칙과 가림 표시(PL-MEMBER).
library;

/// 서버가 메일을 보낼 수 있는 주소(mail-address.ts)와 같게 거른다.
final _email = RegExp(
  r'^[^\s@,;<>"():\\]+@[^\s@,;<>"():\\]+\.[^\s@,;<>"():\\]{2,}$',
);
final _phone = RegExp(r'^01[016789]\d{7,8}$');
final _letter = RegExp(r'[A-Za-z]');
final _digit = RegExp(r'\d');
final _special = RegExp(r'[!-/:-@\[-`{-~]');
final _passwordChars = RegExp(r'^[!-~]{8,20}$');

bool isEmail(String value) => _email.hasMatch(value);

bool isPhone(String value) => _phone.hasMatch(value);

/// 영문 · 숫자 · 특수문자를 모두 포함한 8~20자(MBR-14).
bool isPassword(String value) =>
    _passwordChars.hasMatch(value) &&
    _letter.hasMatch(value) &&
    _digit.hasMatch(value) &&
    _special.hasMatch(value);

/// 입력한 값이 규칙에 맞지 않을 때 칸 아래에 보일 문구. 비어 있으면 보이지 않는다.
String? passwordError(String value) => value.isEmpty || isPassword(value)
    ? null
    : '영문, 숫자, 특수문자를 모두 포함해 8~20자로 입력하세요.';

String? confirmError(String confirm, String password) =>
    confirm.isEmpty || confirm == password ? null : '비밀번호가 일치하지 않습니다.';

String? phoneError(String value) =>
    value.isEmpty || isPhone(value) ? null : '휴대폰번호를 정확히 입력하세요.';

/// 김지영 → 김*영, 김영 → 김*
String maskName(String name) {
  if (name.length < 2) return name;
  if (name.length == 2) return '${name[0]}*';
  return name[0] + '*' * (name.length - 2) + name[name.length - 1];
}

/// 01012345678 → 010-****-5678
String maskPhone(String phone) => phone.length < 10
    ? phone
    : '${phone.substring(0, 3)}-****-${phone.substring(phone.length - 4)}';

/// 01012345678 → 010-1234-5678
String formatPhone(String phone) => phone.length < 10
    ? phone
    : '${phone.substring(0, 3)}-${phone.substring(3, phone.length - 4)}-${phone.substring(phone.length - 4)}';

/// kj12345@naver.com → kj***@naver.com
String maskEmail(String email) {
  final at = email.indexOf('@');
  if (at < 0) return email;
  return '${email.substring(0, at < 3 ? 1 : 2)}***${email.substring(at)}';
}
