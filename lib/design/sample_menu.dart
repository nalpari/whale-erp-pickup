/// 매장 화면의 예시 메뉴와 공지. 어느 점포를 열어도 같고 값은 모두 가짜다.
library;

import '../widgets/badges.dart';

typedef SampleMenuItem = ({
  String name,
  String description,
  int price,

  /// 할인 전 금액.
  int? original,
  List<MenuBadge> badges,
  bool soldOut,
  String photo,
});

const sampleIntro = '스페셜티 커피의 환상적인 맛';

const sampleNotice =
    '이번 신메뉴는 말차+크림 음료 3종입니다!\n'
    '9월16일부터 일주일간 1,000원 할인된 금액으로 만날 수 있습니다. 준비한 수량이 모두 팔리면 일찍 끝납니다.';

/// 매장 사진. 시안의 사진이 한 장이라 같은 사진을 자리와 크기만 바꿔 보인다. 가로 · 세로 자리와 확대.
const samplePhotos = [
  (0.0, 0.0, 1.0),
  (-1.0, 0.35, 1.7),
  (1.0, 0.2, 1.6),
  (0.0, -0.9, 1.0),
  (0.4, 0.9, 1.3),
];

const _new = (name: '신메뉴', color: '#4C4DDC');
const _hot = (name: 'HOT', color: '#DC2F43');
const _ice = (name: 'ICE', color: '#4FBFFF');

/// 목록에서 메뉴상세를 바로 열 때 보이는 메뉴. 시안의 값이다.
const sampleMenu = (
  name: '스위츠 복숭아 아이스티',
  description: '상큼한 복숭아의 달콤함과 부드러운 복숭아요거트',
  price: 6000,
  original: 8600,
  badges: [_new, _hot, _ice],
  soldOut: false,
  photo: 'coffee_black',
);

/// 매장을 처음 열 때 장바구니에 있는 수량.
const sampleCart = 4;

/// 1단계 분류와 그 메뉴. 보이는 순서다.
const sampleCategories = <(String, List<SampleMenuItem>)>[
  (
    '시그니처',
    [
      (
        name: '말차코튼샷라떼',
        description: '상큼한 복숭아의 달콤함과 부드러운 복숭아요거트',
        price: 6000,
        original: 8600,
        badges: [_new, _hot, _ice],
        soldOut: false,
        photo: 'coffee_iced',
      ),
      (
        name: '흑임자크림라떼',
        description: '고소한 흑임자 크림을 두껍게 올린 달콤하고 진한 라떼',
        price: 6500,
        original: 7000,
        badges: [],
        soldOut: true,
        photo: 'coffee_latte',
      ),
      (
        name: '복숭아요거트티',
        description: '복숭아 과육과 요거트를 얼음과 함께 담은 산뜻한 티',
        price: 5800,
        original: 6800,
        badges: [_new],
        soldOut: false,
        photo: 'fruit_tea',
      ),
      (
        name: '무교아인슈페너',
        description: '차가운 생크림과 진한 커피를 섞지 않고 즐기는 한 잔',
        price: 5500,
        original: null,
        badges: [],
        soldOut: false,
        photo: 'coffee_cream',
      ),
    ],
  ),
  (
    '에이드&주스',
    [
      (
        name: '레몬에이드',
        description: '직접 짠 레몬즙에 탄산수를 더한 새콤한 에이드',
        price: 5000,
        original: null,
        badges: [_ice],
        soldOut: false,
        photo: 'fruit_tea',
      ),
      (
        name: '자몽에이드',
        description: '쌉싸름한 자몽 과육이 톡톡 씹히는 시원한 에이드',
        price: 5300,
        original: 5800,
        badges: [],
        soldOut: false,
        photo: 'fruit_tea',
      ),
    ],
  ),
  (
    '논커피',
    [
      (
        name: '제주말차라떼',
        description: '제주에서 자란 말차를 우유에 진하게 풀어낸 라떼',
        price: 5500,
        original: null,
        badges: [],
        soldOut: false,
        photo: 'coffee_cream',
      ),
      (
        name: '밤꿀밀크티',
        description: '향긋한 홍차와 우유에 밤꿀을 더해 은은하게 단 밀크티',
        price: 5600,
        original: 6200,
        badges: [_hot, _ice],
        soldOut: false,
        photo: 'coffee_latte',
      ),
    ],
  ),
  (
    '스무디',
    [
      (
        name: '딸기바나나스무디',
        description: '딸기와 바나나를 통째로 갈아 넣어 든든한 스무디',
        price: 6200,
        original: null,
        badges: [],
        soldOut: false,
        photo: 'fruit_tea',
      ),
      (
        name: '망고스무디',
        description: '잘 익은 망고만 얼려 곱게 갈아낸 진하고 부드러운 스무디',
        price: 6200,
        original: 6900,
        badges: [],
        soldOut: true,
        photo: 'fruit_tea',
      ),
    ],
  ),
  (
    '스무디&프라페',
    [
      (
        name: '초코쿠키프라페',
        description: '바삭한 쿠키 조각이 씹히는 달콤하고 시원한 초코 프라페',
        price: 6400,
        original: null,
        badges: [],
        soldOut: false,
        photo: 'coffee_iced',
      ),
      (
        name: '카라멜프라페',
        description: '커피와 카라멜 소스를 얼음과 함께 갈아낸 프라페',
        price: 6300,
        original: null,
        badges: [],
        soldOut: false,
        photo: 'coffee_latte',
      ),
    ],
  ),
];
