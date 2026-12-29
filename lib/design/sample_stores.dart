/// 홈 · 검색하기 · 즐겨찾기가 함께 쓰는 예시 점포와 주소. 이름과 값은 모두 가짜다.
library;

typedef SampleMenu = ({String name, int price});

typedef SampleStore = ({
  String name,

  /// 점포 메인에서 먼저 보이는 순서.
  List<SampleMenu> menus,
  int favorites,
  int orders,
  double meters,
  String dong,
  bool open,
  String photo,
});

/// 점포에 보이는 메뉴 이름을 앞에서부터 [count] 개 잇는다.
String menuNames(SampleStore store, int count) =>
    store.menus.take(count).map((m) => m.name).join(', ');

int byNear(SampleStore a, SampleStore b) => a.meters.compareTo(b.meters);
int byOrders(SampleStore a, SampleStore b) => b.orders.compareTo(a.orders);
int byFavorites(SampleStore a, SampleStore b) =>
    b.favorites.compareTo(a.favorites);
int byName(SampleStore a, SampleStore b) => a.name.compareTo(b.name);

/// 앞의 기준이 같으면 다음 기준으로 정렬한다.
List<SampleStore> sortStores(
  Iterable<SampleStore> stores,
  List<Comparator<SampleStore>> by,
) => stores.toList()
  ..sort(
    (a, b) => by.map((f) => f(a, b)).firstWhere((v) => v != 0, orElse: () => 0),
  );

/// 글자가 들어 있는지 본다. 대소문자는 가리지 않는다.
bool hasText(String text, String query) =>
    text.toLowerCase().contains(query.trim().toLowerCase());

const sampleStores = <SampleStore>[
  (
    name: '힘이나는커피생활 무교점',
    menus: [
      (name: '아메리카노', price: 3500),
      (name: '요거트', price: 5000),
      (name: '쿠키', price: 2800),
    ],
    favorites: 28,
    orders: 34,
    meters: 58,
    dong: '중구 무교동',
    open: false,
    photo: 'coffee_iced',
  ),
  (
    name: '고래커피 시청점',
    menus: [
      (name: '카페라떼', price: 4500),
      (name: '더블샷 아메리카노', price: 3500),
      (name: '콜드브루', price: 4900),
    ],
    favorites: 112,
    orders: 87,
    meters: 240,
    dong: '중구 태평로1가',
    open: true,
    photo: 'coffee_latte',
  ),
  (
    name: '초록찻집 을지로점',
    menus: [
      (name: '레몬티', price: 5500),
      (name: '아메리카노', price: 3800),
      (name: '마들렌', price: 3000),
    ],
    favorites: 9,
    orders: 156,
    meters: 420,
    dong: '중구 을지로1가',
    open: true,
    photo: 'fruit_tea',
  ),
  (
    name: '달빛로스터스 광화문점',
    menus: [
      (name: '크림라떼', price: 6000),
      (name: '아메리카노', price: 4500),
      (name: '휘낭시에', price: 3200),
    ],
    favorites: 64,
    orders: 203,
    meters: 610,
    dong: '종로구 세종로',
    open: true,
    photo: 'coffee_cream',
  ),
  (
    name: '파도에스프레소 명동점',
    menus: [
      (name: '에스프레소', price: 3000),
      (name: '콘파냐', price: 3900),
      (name: '디카페인 아메리카노', price: 4200),
    ],
    favorites: 231,
    orders: 98,
    meters: 980,
    dong: '중구 명동1가',
    open: false,
    photo: 'coffee_iced',
  ),
  (
    name: '모퉁이커피 서촌점',
    menus: [
      (name: '바닐라라떼', price: 5200),
      (name: '더블샷 아메리카노', price: 4000),
      (name: '베이글', price: 4500),
    ],
    favorites: 77,
    orders: 45,
    meters: 1300,
    dong: '종로구 통의동',
    open: true,
    photo: 'coffee_latte',
  ),
  (
    name: '하루한잔 충정로점',
    menus: [
      (name: '복숭아티', price: 4800),
      (name: '아메리카노', price: 2500),
      (name: '카스텔라', price: 3500),
    ],
    favorites: 143,
    orders: 312,
    meters: 1900,
    dong: '서대문구 충정로3가',
    open: true,
    photo: 'fruit_tea',
  ),
  (
    name: '구름라떼 신촌점',
    menus: [
      (name: '구름라떼', price: 5800),
      (name: '카페모카', price: 5200),
      (name: '크로플', price: 6500),
    ],
    favorites: 35,
    orders: 128,
    meters: 3800,
    dong: '서대문구 창천동',
    open: true,
    photo: 'coffee_cream',
  ),
];

/// 검색하기에서 찾는 점포. 홈의 점포에 점포명으로 찾을 세 곳을 더한다. 뒤의 두 곳은 5km 밖이다.
const searchStores = <SampleStore>[
  ...sampleStores,
  (
    name: '아메리카노 신촌점',
    menus: [(name: '아메리카노', price: 3000), (name: '토스트', price: 4000)],
    favorites: 52,
    orders: 76,
    meters: 3500,
    dong: '서대문구 신촌동',
    open: true,
    photo: 'coffee_latte',
  ),
  (
    name: '아메리카노 상암점',
    menus: [(name: '아메리카노', price: 3000), (name: '토스트', price: 4000)],
    favorites: 41,
    orders: 64,
    meters: 7200,
    dong: '마포구 상암동',
    open: true,
    photo: 'coffee_latte',
  ),
  (
    name: '아메리카노 판교점',
    menus: [(name: '아메리카노', price: 3000), (name: '토스트', price: 4000)],
    favorites: 18,
    orders: 22,
    meters: 21000,
    dong: '성남시 백현동',
    open: false,
    photo: 'coffee_latte',
  ),
];

/// 찜한 점포. 최근에 찜한 것부터다.
final sampleFavorites = [
  for (final i in [3, 7, 0, 2, 1]) sampleStores[i],
];

/// 저장한 주소. 최대 [maxPlaces] 개이고 별칭은 없다.
const samplePlaces = [
  '서울 서대문구 연세로5다길 22',
  '경기 성남시 분당구 판교역로 146번길 20',
  '서울 중구 무교로 16',
  '서울 종로구 세종대로 175',
];

const maxPlaces = 5;

/// 주소검색에서 찾는 건물. [lot] 은 지번 주소이고 화면에는 보이지 않는다.
typedef SampleAddress = ({String name, String address, String lot});

const sampleAddresses = <SampleAddress>[
  (name: '현대백화점 판교점', address: '경기 성남시 분당구 판교역로146번길 20', lot: '백현동 541'),
  (name: '현대백화점 판교점 2관', address: '경기 성남시 분당구 판교역로146번길 21', lot: '백현동 542'),
  (name: '현대백화점 판교점 3관', address: '경기 성남시 분당구 판교역로146번길 22', lot: '백현동 543'),
  (name: '현대백화점 판교점 4관', address: '경기 성남시 분당구 판교역로146번길 23', lot: '백현동 544'),
  (name: '현대백화점 판교점 5관', address: '경기 성남시 분당구 판교역로146번길 24', lot: '백현동 545'),
  (name: '현대백화점 판교점 6관', address: '경기 성남시 분당구 판교역로146번길 25', lot: '백현동 546'),
  (name: '서울특별시청', address: '서울 중구 세종대로 110', lot: '태평로1가 31'),
];

/// 띄어쓴 말이 모두 든 건물을 찾는다.
List<SampleAddress> findAddresses(String query) {
  final words = query.trim().split(RegExp(r'\s+'));
  return [
    for (final a in sampleAddresses)
      if (words.every((w) => hasText('${a.name} ${a.address} ${a.lot}', w))) a,
  ];
}
