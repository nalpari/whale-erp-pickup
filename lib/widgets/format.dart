/// 천 단위 쉼표 「12,000」.
String comma(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

/// 금액 「12,000원」.
String won(int amount) => '${comma(amount)}원';

String _two(int n) => (n % 100).toString().padLeft(2, '0');

/// 시각 「09:18」.
String clock(DateTime at) => '${_two(at.hour)}:${_two(at.minute)}';

/// 날짜와 시각 「26.11.04 09:18」.
String dateClock(DateTime at) =>
    '${_two(at.year)}.${_two(at.month)}.${_two(at.day)} ${clock(at)}';

/// 영수증의 날짜와 시각 「2026-11-04 09 : 18 : 25」(S-ERVIEW). 시각 안에서는 줄이 바뀌지 않는다.
String stamp(DateTime at) =>
    '${at.year}-${_two(at.month)}-${_two(at.day)} '
    '${[at.hour, at.minute, at.second].map(_two).join('\u00A0:\u00A0')}';

/// 숫자만 저장된 전화번호에 하이픈을 넣는다 — 관리자 웹과 같은 규칙(SIF-04). 모르는 꼴은 그대로.
String phone(String digits) {
  String split(RegExp r) =>
      digits.replaceFirstMapped(r, (m) => '${m[1]}-${m[2]}-${m[3]}');
  if (RegExp(r'^050\d{9}$').hasMatch(digits)) {
    return split(RegExp(r'^(\d{4})(\d{4})(\d{4})$'));
  }
  if (!RegExp(r'^\d{9,11}$').hasMatch(digits)) return digits;
  if (digits.startsWith('02')) return split(RegExp(r'^(02)(\d{3,4})(\d{4})$'));
  return split(RegExp(r'^(\d{3})(\d{3,4})(\d{4})$'));
}
