/// 주문 완료 · 주문내역 · 주문상세 · 홈의 재주문 카드의 예시 값. 모두 가짜다.
library;

import 'dart:math' show min;

import '../widgets/format.dart';
import 'sample_cart.dart';
import 'sample_options.dart';

/// 취소한 주문의 결과. [reason] 은 점포가 고른 사유나 자동 취소 안내이고, 고객 취소는 없다(S-ODVIEW).
/// [refundedAt] 은 환불이 끝난 시각이고, 끝나지 않았으면 없다.
typedef SampleCancel = ({String? reason, DateTime? refundedAt});

/// 영수증의 점포 · 사업자 정보. 실제 점포로 보이지 않게 번호를 0 으로 채웠다.
typedef SampleSeller = ({
  String phone,
  String address,
  String owner,
  String businessNumber,
});

class SampleOrder {
  const SampleOrder({
    required this.number,
    required this.store,
    required this.photo,
    required this.lines,
    required this.times,
    required this.minutes,
    this.note = '',
    this.method = PayMethod.card,
    this.discount = 0,
    this.taxFree = const {},
    this.cancel,
  });

  /// 픽업번호. 앞자리 0 없이 보인다(ORD-16).
  final int number;
  final String store;

  /// 대표 메뉴의 사진.
  final String photo;
  final List<SampleCartLine> lines;

  /// 결제 · 접수 · 제조완료 · 픽업 시각. 지금 단계까지만 있다.
  final List<DateTime> times;

  /// 예상 픽업시간(분). 0 이면 「지금」이다.
  final int minutes;

  /// 요청사항. 없으면 빈 글이다.
  final String note;
  final PayMethod method;

  /// 지금은 할인이 없어 늘 0 이다(DC-P2ORDR).
  final int discount;

  /// 면세 메뉴의 이름.
  final Set<String> taxFree;
  final SampleCancel? cancel;

  /// 진행 단계 가운데 지금 단계의 자리.
  int get step => times.length - 1;
  DateTime get paidAt => times.first;

  /// 픽업 예정 시각 = 결제 시각 + 고른 분(ORD-17).
  DateTime get pickupAt => paidAt.add(Duration(minutes: minutes));

  /// 전체 수량의 합.
  int get count => _count(lines);

  String get summary => orderSummary(lines);

  /// 주문 금액.
  int get amount => _sum(lines);

  /// 결제 금액.
  int get paid => amount - discount;

  /// 과세 금액 + 부가세 + 면세 금액 = 결제 금액. 실제 값은 서버가 계산해 저장한다(ORD-20).
  ({int supply, int vat, int free}) get tax {
    final free = min(
      paid,
      _sum(lines.where((line) => taxFree.contains(line.name))),
    );
    final taxed = paid - free;
    final vat = (taxed / 11).round();
    return (supply: taxed - vat, vat: vat, free: free);
  }

  SampleSeller get seller => (
    phone: '02-000-0000',
    address: store == sampleCartStore.name
        ? sampleCartAddress
        : '서울특별시 종로구 예시로 1, 1층 (예시동)',
    owner: '홍길동',
    businessNumber: '000-00-00000',
  );

  /// 주문번호. YYMMDD + 점포코드 6자리 + 일련번호 4자리(ORD-15).
  String get no => [
    for (final n in [paidAt.year % 100, paidAt.month, paidAt.day])
      '$n'.padLeft(2, '0'),
    '000516',
    // 픽업번호와 일련번호가 0시에 900 과 1 로 함께 시작한다.
    '${number - 899}'.padLeft(4, '0'),
  ].join();
}

int _count(Iterable<SampleCartLine> lines) =>
    lines.fold(0, (sum, line) => sum + line.count);

int _sum(Iterable<SampleCartLine> lines) =>
    lines.fold(0, (sum, line) => sum + lineTotal(line, line.count));

/// 상품 요약(2026-12-29 오너 결정, 「외 N건」은 2026-12-31 오너 결정). 홈 · 주문 완료 · 주문내역이 함께 쓴다.
/// 한 가지 메뉴면 「아메리카노 3개」, 서로 다른 메뉴가 있으면 「아메리카노 외 2건」이고
/// N 은 전체 수량 − 1 이다(F-ORDLST). 「외 N건」 사이에서는 줄이 바뀌지 않는다.
String orderSummary(List<SampleCartLine> lines) {
  final menu = lines.first.name;
  final count = _count(lines);
  return lines.every((line) => line.name == menu)
      ? '$menu $count개'
      : '$menu 외\u00A0${count - 1}건';
}

/// 재주문 카드의 상품 요약과 결제 금액. 「아메리카노 외 2건, 9,300원」.
String reorderSummary(List<SampleCartLine> lines) =>
    '${orderSummary(lines)}, ${won(_sum(lines))}';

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
  times: [DateTime(2026, 11, 4, 9, 18, 25), DateTime(2026, 11, 4, 9, 20)],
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
    method: PayMethod.kakao,
    store: _jongno,
    photo: 'coffee_latte',
    lines: [
      _line(_matcha, 6000, 2, [_ice, _regular]),
      _line(_matcha, 6000, 1, [_ice, _large]),
    ],
    times: [DateTime(2026, 11, 4, 9, 31, 8)],
    minutes: 20,
  ),
  SampleOrder(
    number: 906,
    store: '고래커피 시청점',
    photo: 'coffee_black',
    lines: [_line('콜드브루', 4900, 2)],
    times: [
      DateTime(2026, 11, 4, 8, 52, 47),
      DateTime(2026, 11, 4, 8, 54),
      DateTime(2026, 11, 4, 9, 3),
    ],
    minutes: 15,
    note: '연하게 해주세요.',
  ),
  // 서로 다른 메뉴를 함께 주문했다.
  SampleOrder(
    number: 925,
    store: _jongno,
    photo: 'coffee_latte',
    lines: [
      _line(_matcha, 6000, 1, [_ice, _regular]),
      _line('아메리카노', 3500, 2, [_ice]),
    ],
    times: [DateTime(2026, 11, 4, 9, 12, 41), DateTime(2026, 11, 4, 9, 14)],
    minutes: 20,
  ),
  SampleOrder(
    number: 942,
    method: PayMethod.naver,
    store: _jongno,
    photo: 'coffee_latte',
    lines: [
      _line(_matcha, 6000, 3, [_ice, _regular]),
    ],
    times: [
      DateTime(2026, 10, 28, 12, 6, 33),
      DateTime(2026, 10, 28, 12, 7),
      DateTime(2026, 10, 28, 12, 15),
      DateTime(2026, 10, 28, 12, 21),
    ],
    minutes: 15,
  ),
  SampleOrder(
    number: 917,
    method: PayMethod.toss,
    store: '초록찻집 을지로점',
    photo: 'fruit_tea',
    lines: [_line('레몬티', 5500, 1)],
    times: [
      DateTime(2026, 10, 15, 15, 40, 19),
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
      DateTime(2026, 9, 30, 8, 20, 52),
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
    times: [DateTime(2026, 11, 3, 18, 5, 14)],
    minutes: 10,
    cancel: (reason: null, refundedAt: null),
  ),
  // 점포가 제조 중에 취소했다.
  SampleOrder(
    number: 911,
    store: '고래커피 시청점',
    photo: 'coffee_iced',
    lines: [_line('더블샷 아메리카노', 3500, 2)],
    times: [DateTime(2026, 10, 21, 13, 10, 36), DateTime(2026, 10, 21, 13, 12)],
    minutes: 20,
    note: '얼음 적게 넣어주세요',
    cancel: (
      reason: '재료가 소진되었습니다',
      refundedAt: DateTime(2026, 10, 21, 13, 16, 40),
    ),
  ),
  // 접수하지 않아 서버가 취소했다.
  SampleOrder(
    number: 905,
    store: '초록찻집 을지로점',
    photo: 'fruit_tea',
    lines: [_line('레몬티', 5500, 1)],
    times: [DateTime(2026, 10, 7, 20, 44, 5)],
    minutes: 5,
    method: PayMethod.toss,
    cancel: (
      reason: '매장이 주문을 확인하지 못해 자동으로 취소되었습니다.',
      refundedAt: DateTime(2026, 10, 7, 20, 54, 12),
    ),
  ),
];

/// 재주문 카드. [photo] 는 첫 번째 메뉴의 사진이다.
typedef SampleReorder = ({
  String name,
  List<SampleCartLine> lines,
  bool open,
  String photo,
});

/// 최근 주문 5건. 같은 점포는 하나만 보인다(F-REORDR).
final sampleReorders = <SampleReorder>[
  (
    name: '힘이나는커피생활 본점',
    lines: [
      _line('아메리카노', 3500, 1),
      _line('마들렌', 3000, 1),
      _line('쿠키', 2800, 1),
    ],
    open: true,
    photo: 'coffee_iced',
  ),
  (
    name: '파도에스프레소 명동점',
    lines: [_line('콘파냐', 3900, 2)],
    open: false,
    photo: 'coffee_cream',
  ),
  (
    name: '초록찻집 을지로점',
    lines: [_line('레몬티', 5500, 1)],
    open: true,
    photo: 'fruit_tea',
  ),
  (
    name: '달빛로스터스 광화문점',
    lines: [_line('크림라떼', 6000, 2), _line('아메리카노', 4500, 2)],
    open: true,
    photo: 'coffee_cream',
  ),
  (
    name: '고래커피 시청점',
    lines: [_line('콜드브루', 4900, 1)],
    open: true,
    photo: 'coffee_black',
  ),
];

/// 메뉴 줄의 단가 · 수량 · 금액(S-ODVIEW).
List<String> linePrices(SampleCartLine line) => [
  won(line.price),
  '${line.count}개',
  won(line.price * line.count),
];

/// 옵션 이름. 수량이 2 이상이면 「×수량」을 붙인다(S-ODVIEW).
String pickedLabel(SamplePicked option) => switch (option.count) {
  final many? when many > 1 => '${option.name} ×$many',
  _ => option.name,
};

/// 옵션 줄의 단가 · 메뉴 수량 · 금액. 0원이면 이름만 보이므로 비어 있다(S-ODVIEW).
List<String> pickedPrices(SamplePicked option, int count) => [
  if (option.price > 0) ...[
    won(option.price),
    '$count개',
    '+${won(option.price * count)}',
  ],
];

/// 시안의 문구다(2026-12-28 오너 결정). 명세(S-PRTIME)는 「5분 후 픽업합니다.」이고 「지금」이 없다.
String pickupNotice(int minutes) =>
    minutes == 0 ? '지금 픽업할게요' : '$minutes분 후 픽업할게요';
