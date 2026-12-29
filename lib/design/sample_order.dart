/// 주문 완료 · 주문내역 · 주문상세의 예시 값. 모두 가짜다.
library;

import 'sample_cart.dart';
import 'sample_options.dart';

/// 취소한 주문의 결과. [reason] 은 점포가 고른 사유나 자동 취소 안내이고, 고객 취소는 없다(S-ODVIEW).
typedef SampleCancel = ({String? reason, bool refunded});

class SampleOrder {
  const SampleOrder({
    required this.number,
    required this.store,
    required this.photo,
    required this.lines,
    required this.times,
    required this.minutes,
    this.note = '',
    this.cancel,
  });

  /// 픽업번호. 앞자리 0 없이 보인다(ORD-16).
  final int number;
  final String store;
  final String photo;
  final List<SampleCartLine> lines;

  /// 결제 · 접수 · 제조완료 · 픽업 시각. 지금 단계까지만 있다.
  final List<DateTime> times;

  /// 예상 픽업시간(분). 0 이면 「지금」이다.
  final int minutes;

  /// 요청사항. 없으면 빈 글이다.
  final String note;
  final SampleCancel? cancel;

  /// 진행 단계 가운데 지금 단계의 자리.
  int get step => times.length - 1;
  DateTime get paidAt => times.first;

  /// 픽업 예정 시각 = 결제 시각 + 고른 분(ORD-17).
  DateTime get pickupAt => paidAt.add(Duration(minutes: minutes));

  /// 대표 메뉴. 주문의 첫 상품이다.
  String get menu => lines.first.name;

  /// 전체 수량의 합.
  int get count => lines.fold(0, (sum, line) => sum + line.count);

  /// 주문금액이자 결제 금액. 할인이 없다(DC-P2ORDR).
  int get amount =>
      lines.fold(0, (sum, line) => sum + lineTotal(line, line.count));

  /// 주문번호. YYMMDD + 점포코드 6자리 + 일련번호 4자리(ORD-15).
  String get no => [
    for (final n in [paidAt.year % 100, paidAt.month, paidAt.day])
      '$n'.padLeft(2, '0'),
    '000516',
    // 픽업번호와 일련번호가 0시에 900 과 1 로 함께 시작한다.
    '${number - 899}'.padLeft(4, '0'),
  ].join();
}

/// 점포의 기본 번호대(900 ~ 999) 안의 번호.
const sampleOrderNumber = 928;

const _ice = (name: 'ICE', price: 1300, count: null);
const _large = (name: '특대', price: 300, count: null);
const _regular = (name: '보통', price: 0, count: null);
const _milk = (name: '오크밀크로 변경', price: 500, count: null);

SampleCartLine _line(
  String name,
  int price,
  int count, [
  List<SamplePicked> options = const [],
]) =>
    (name: name, price: price, original: null, options: options, count: count);

/// 주문 완료의 시안 값.
final sampleOrder = SampleOrder(
  number: sampleOrderNumber,
  store: '힘이나는커피생활 무교점',
  photo: 'coffee_iced',
  lines: [
    _line('아메리카노', 3500, 3, [_ice, _large, _milk]),
  ],
  times: [DateTime(2026, 11, 4, 9, 40)],
  minutes: 5,
);

/// 주문상세의 시안 값. 메뉴 · 옵션 · 요청사항은 시안 그대로이고 금액은 계산한다.
final sampleDetail = SampleOrder(
  number: sampleOrderNumber,
  store: '힘이 나는 커피 생활 종로 젊음의 거리점',
  photo: 'coffee_iced',
  lines: [
    _line('아메리카노', 2600, 1, const [
      (name: 'ICED', price: 0, count: null),
      (name: 'M', price: 0, count: null),
      (name: '샷 추가', price: 500, count: 2),
    ]),
  ],
  times: [DateTime(2026, 11, 4, 9, 18), DateTime(2026, 11, 4, 9, 20)],
  minutes: 30,
  note: '얼음 많이 넣어 주세요.',
);

const _jongno = '힘이나는 커피생활 종로점';
const _matcha = '코튼크림말차라떼';

/// 주문내역의 예시 주문. 순서는 화면이 정한다.
final sampleOrders = <SampleOrder>[
  sampleDetail,
  SampleOrder(
    number: 931,
    store: _jongno,
    photo: 'coffee_latte',
    lines: [
      _line(_matcha, 6000, 2, [_ice, _regular]),
      _line(_matcha, 6000, 1, [_ice, _large]),
    ],
    times: [DateTime(2026, 11, 4, 9, 31)],
    minutes: 20,
  ),
  SampleOrder(
    number: 906,
    store: '고래커피 시청점',
    photo: 'coffee_black',
    lines: [_line('콜드브루', 4900, 2)],
    times: [
      DateTime(2026, 11, 4, 8, 52),
      DateTime(2026, 11, 4, 8, 54),
      DateTime(2026, 11, 4, 9, 3),
    ],
    minutes: 15,
    note: '연하게 해주세요.',
  ),
  SampleOrder(
    number: 942,
    store: _jongno,
    photo: 'coffee_latte',
    lines: [
      _line(_matcha, 6000, 3, [_ice, _regular]),
    ],
    times: [
      DateTime(2026, 10, 28, 12, 6),
      DateTime(2026, 10, 28, 12, 7),
      DateTime(2026, 10, 28, 12, 15),
      DateTime(2026, 10, 28, 12, 21),
    ],
    minutes: 15,
  ),
  SampleOrder(
    number: 917,
    store: '초록찻집 을지로점',
    photo: 'fruit_tea',
    lines: [_line('레몬티', 5500, 1)],
    times: [
      DateTime(2026, 10, 15, 15, 40),
      DateTime(2026, 10, 15, 15, 41),
      DateTime(2026, 10, 15, 15, 47),
      DateTime(2026, 10, 15, 15, 52),
    ],
    minutes: 10,
  ),
  SampleOrder(
    number: 903,
    store: '달빛로스터스 광화문점',
    photo: 'coffee_cream',
    lines: [_line('크림라떼', 6000, 2)],
    times: [
      DateTime(2026, 9, 30, 8, 20),
      DateTime(2026, 9, 30, 8, 22),
      DateTime(2026, 9, 30, 8, 30),
      DateTime(2026, 9, 30, 8, 33),
    ],
    minutes: 10,
  ),
  // 고객이 접수 전에 취소했고 환불이 끝나지 않았다.
  SampleOrder(
    number: 922,
    store: _jongno,
    photo: 'coffee_latte',
    lines: [
      _line(_matcha, 6000, 3, [_ice, _regular]),
    ],
    times: [DateTime(2026, 11, 3, 18, 5)],
    minutes: 10,
    cancel: (reason: null, refunded: false),
  ),
  // 점포가 제조 중에 취소했다.
  SampleOrder(
    number: 911,
    store: '고래커피 시청점',
    photo: 'coffee_iced',
    lines: [_line('더블샷 아메리카노', 3500, 2)],
    times: [DateTime(2026, 10, 21, 13, 10), DateTime(2026, 10, 21, 13, 12)],
    minutes: 20,
    note: '얼음 적게 넣어주세요',
    cancel: (reason: '재료가 소진되었습니다', refunded: true),
  ),
  // 접수하지 않아 서버가 취소했다.
  SampleOrder(
    number: 905,
    store: '초록찻집 을지로점',
    photo: 'fruit_tea',
    lines: [_line('레몬티', 5500, 1)],
    times: [DateTime(2026, 10, 7, 20, 44)],
    minutes: 5,
    cancel: (reason: '매장이 주문을 확인하지 못해 자동으로 취소되었습니다.', refunded: true),
  ),
];

/// 「아메리카노 외 2건」. N 은 전체 수량 − 1 이고 1개면 메뉴 이름만 보인다(S-OCDONE).
String orderSummary(String menu, int count) =>
    count > 1 ? '$menu 외 ${count - 1}건' : menu;

/// 시안의 문구다(2026-12-28 오너 결정). 명세(S-PRTIME)는 「5분 후 픽업합니다.」이고 「지금」이 없다.
String pickupNotice(int minutes) =>
    minutes == 0 ? '지금 픽업할게요' : '$minutes분 후 픽업할게요';
