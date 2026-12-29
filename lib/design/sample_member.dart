/// 마이페이지의 예시 회원. 시안의 값은 실제 사람의 것일 수 있어 모두 가짜 값으로 바꿨다.
class SampleMember {
  const SampleMember({
    this.name = '홍길동',
    this.email = 'hong@example.com',
    this.phone = '010 **** 0000',
  });

  final String name;
  final String email;

  /// 가운데 4자리를 가린 번호(MBR-34).
  final String phone;
}

/// 시안의 값. 실제 앱은 설치된 앱의 버전을 보인다.
const sampleVersion = '2.116.0';
