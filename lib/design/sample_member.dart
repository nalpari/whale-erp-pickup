import 'package:flutter/widgets.dart' show StringCharacters;

/// 마이페이지와 내정보 수정의 예시 회원. 시안의 값은 실제 사람의 것일 수 있어 모두 가짜 값으로 바꿨다.
class SampleMember {
  const SampleMember({
    this.name = '홍길동',
    this.email = 'hong@example.com',
    this.phone = '010 **** 0000',
  });

  final String name;
  final String email;

  /// 가운데를 가린 이름(F-WTHDRW). 두 글자면 뒤 글자를 가린다.
  String get maskedName {
    final chars = name.characters;
    if (chars.length < 2) return name;
    if (chars.length == 2) return '${chars.first}*';
    return '${chars.first}${'*' * (chars.length - 2)}${chars.last}';
  }

  /// 가운데 4자리를 가린 번호(MBR-34).
  final String phone;
}

/// 시안의 값. 실제 앱은 설치된 앱의 버전을 보인다.
const sampleVersion = '2.116.0';

/// 현재 비밀번호 확인 시트에서 맞는 값. 서버가 없어 화면 안에서만 비교한다.
const samplePassword = 'whale123!';
