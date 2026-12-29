/// 회원 화면 시안이 함께 쓰는 입력 규칙.
library;

final emailRule = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

/// 영문 · 숫자 · 특수문자를 모두 포함한 8~20자(MBR-14).
final passwordRule = RegExp(
  r'^(?=.*[A-Za-z])(?=.*[0-9])(?=.*[!-/:-@\[-`{-~])[!-~]{8,20}$',
);

/// 회원가입 · 비밀번호 찾기 · 비밀번호 재설정이 함께 쓰는 문구.
const passwordGuide = '영문+숫자+특수문자 8~20자';
const passwordAgain = '비밀번호 재입력';
const passwordSame = '비밀번호 확인 일치 ✓';
