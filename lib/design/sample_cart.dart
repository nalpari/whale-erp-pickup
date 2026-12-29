/// 장바구니의 예시 값. 시안의 값이고 모두 가짜다.
library;

import 'package:flutter/foundation.dart' show listEquals;

import '../widgets/format.dart';
import 'sample_options.dart';
import 'sample_stores.dart';

typedef SampleCartLine = ({
  String name,
  int price,

  /// 할인 전 금액.
  int? original,

  List<SamplePicked> options,
  int count,
});

/// 최근 담은 것이 위다. 옵션 이름과 금액은 [sampleOptionSets] 와 같다.
const sampleCartLines = <SampleCartLine>[
  (
    name: '복숭아 아이스티',
    price: 6000,
    original: 8600,
    options: [
      (name: 'ICE', price: 1300, count: null),
      (name: '특대', price: 300, count: null),
      (name: '샷 추가', price: 8000, count: 1),
    ],
    count: 1,
  ),
  (name: '복숭아 아이스티', price: 6000, original: 8600, options: [], count: 1),
  (
    name: '복숭아 아이스티',
    price: 6000,
    original: 8600,
    options: [
      (name: 'ICE', price: 1300, count: null),
      (name: '보통', price: 0, count: null),
    ],
    count: 1,
  ),
];

/// (단가 + 옵션 금액) × 수량(S-CEQTYD).
int lineTotal(SampleCartLine line, int count) =>
    (line.price + optionTotal(line.options)) * count;

/// 한 줄에 담을 수 있는 최대 수량.
const maxLineCount = SamplePick.maxCount;

SampleCartLine withOptions(SampleCartLine line, List<SamplePicked> options) => (
  name: line.name,
  price: line.price,
  original: line.original,
  options: options,
  count: line.count,
);

SampleCartLine withCount(SampleCartLine line, int count) => (
  name: line.name,
  price: line.price,
  original: line.original,
  options: line.options,
  count: count,
);

/// 메뉴와 옵션이 모두 같은지. 같으면 한 줄로 합친다(S-MDCART).
bool sameLine(SampleCartLine a, SampleCartLine b) =>
    a.name == b.name && listEquals(a.options, b.options);

/// 장바구니에 보이는 옵션 이름.
String optionLabel(SamplePicked option) =>
    [option.name, ?option.count].join(' ');

/// 최근 쓴 요청사항. 최근 것이 위고 5개까지다(S-PRNOTE).
const sampleNotes = ['연하게 해주세요.', '얼음 많이 넣어주세요', '얼음 적게 넣어주세요'];

/// 시안의 여섯 칸(2026-12-28 오너 결정). 명세(ORD-17)는 「지금」 없이 5분부터 60분까지 5분 단위다.
const pickupMinutes = [0, 5, 10, 15, 20, 30];

String pickupLabel(int minutes) => minutes == 0 ? '지금' : '$minutes분';

String optionAmount(int price) => '+${won(price)}';

/// 장바구니에 담은 메뉴의 점포.
const sampleCartStore = (
  name: '힘이나는커피생활 신촌점',
  menus: <SampleMenu>[],
  favorites: 28,
  orders: 34,
  meters: 58.0,
  dong: '영등포구',
  open: true,
  photo: 'coffee_iced',
);
const sampleCartAddress = '서울특별시 영등포구 연세로 775';
const sampleCartWalk = '도보 3분';

enum PayMethod {
  card('신용/체크카드', 'pay_card', 'pay_card_on'),
  kakao('카카오페이', 'pay_kakao', 'pay_kakao_on'),
  naver('네이버페이', 'pay_naver', 'pay_naver_on'),
  toss('토스페이', 'pay_toss', null);

  const PayMethod(this.label, this.icon, this.iconOn);

  final String label;
  final String icon;
  final String? iconOn;
}
