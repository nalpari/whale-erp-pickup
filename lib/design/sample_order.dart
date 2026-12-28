/// 주문완료의 예시 값. 시안의 값이고 모두 가짜다.
library;

typedef SampleOrder = ({
  /// 픽업번호. 앞자리 0 없이 보인다(ORD-16).
  int number,
  String store,

  /// 대표 메뉴. 주문의 첫 상품이다.
  String menu,

  /// 전체 수량의 합.
  int count,
  int amount,

  /// 예상 픽업시간(분). 0 이면 「지금」이다.
  int minutes,
  String photo,
});

/// 점포의 기본 번호대(900 ~ 999) 안의 번호.
const sampleOrderNumber = 928;

const sampleOrder = (
  number: sampleOrderNumber,
  store: '힘이나는커피생활 무교점',
  menu: '아메리카노',
  count: 3,
  amount: 16800,
  minutes: 5,
  photo: 'coffee_iced',
);

/// 「아메리카노 외 2건」. N 은 전체 수량 − 1 이고 1개면 메뉴 이름만 보인다(S-OCDONE).
String orderSummary(String menu, int count) =>
    count > 1 ? '$menu 외 ${count - 1}건' : menu;

/// 시안의 문구다(2026-12-28 오너 결정). 명세(S-PRTIME)는 「5분 후 픽업합니다.」이고 「지금」이 없다.
String pickupNotice(int minutes) =>
    minutes == 0 ? '지금 픽업할게요' : '$minutes분 후 픽업할게요';
