/// 매장정보 화면의 예시 값. 시안의 값이고 모두 가짜다. 값이 없으면 그 줄이나 묶음이 보이지 않는다.
class SampleStoreInfo {
  const SampleStoreInfo({
    this.name = '힘이나는커피생활 무교점',
    this.owner = '홍길동',
    this.businessNumber = '1005004111',
    this.address = '서울 성북구 월계로 52 104호 (월곡, 에스엠메디칼)',
    this.phone = '070-1240-0000',
    this.hours = const ['월화수목 07:30~21:00', '토 12:00~18:30'],
    this.breaks = const [],
    this.closedDays = '금, 일',
    this.intro = '합정에서 만나는 최고의 경험, 라떼 맛집\n새로운 커피를 한번 즐겨 보셨으면 좋겠습니다.',
    this.notice =
        '매장 방문 시, 마들렌 무료 제공\n이벤트 기간 : 2025년 00월00일 ~ 00월00일\n준비수량 소진 시 자동 종료',
    this.amenities = const ['주차시설', '화장실', '무선인터넷'],
    this.sns = 'http://www.Instagram.com/A12345',
  });

  final String name;
  final String? owner;

  /// 하이픈 없는 10자리(SIF-14).
  final String? businessNumber;
  final String? address;
  final String? phone;

  /// 시각이 같은 요일을 묶은 줄(SIF-10). 비어 있으면 브레이크 타임과 휴무일도 보이지 않는다(SIF-05).
  final List<String> hours;
  final List<String> breaks;

  /// 「금, 일」. 쉬는 요일이 없으면 「연중무휴」다(SIF-11).
  final String closedDays;
  final String? intro;

  /// 게시 중인 점포 공지. 매장의 오늘의 공지와 같은 글이다(SIF-13).
  final String? notice;
  final List<String> amenities;
  final String? sns;
}
