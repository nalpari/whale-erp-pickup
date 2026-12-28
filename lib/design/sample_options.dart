/// 메뉴상세와 옵션변경의 예시 옵션. 어느 메뉴를 열어도 같고 값은 모두 가짜다.
library;

typedef SampleOption = ({
  String name,

  /// 더하는 금액.
  int price,

  /// 최대 수량. 있으면 0 과 이 값 사이에서 수량을 바꾸고, 없으면 켜고 끄기만 한다(MNU-07).
  int? max,
});

typedef SampleOptionSet = ({
  String name,
  bool required,

  /// 여러 개를 선택하면 체크박스, 아니면 라디오다(MNU-04).
  bool many,
  List<SampleOption> options,
});

/// 담은 옵션 하나. [count] 는 수량을 정하는 옵션에만 있다.
typedef SamplePicked = ({String name, int price, int? count});

/// 옵션에 더하는 금액. 수량과 관계없이 한 번만 더한다(MNU-05).
int optionTotal(List<SamplePicked> picked) =>
    picked.fold(0, (sum, o) => sum + o.price);

const sampleOptionSets = <SampleOptionSet>[
  (
    name: '음료 온도',
    required: true,
    many: false,
    options: [
      (name: 'HOT', price: 1300, max: null),
      (name: 'ICE', price: 1300, max: null),
    ],
  ),
  (
    name: '음료 사이즈',
    required: true,
    many: false,
    options: [
      (name: '보통', price: 0, max: null),
      (name: '특대', price: 300, max: null),
    ],
  ),
  (
    name: '추가 선택',
    required: false,
    many: true,
    options: [
      (name: '샷 추가', price: 8000, max: 5),
      (name: '연하게', price: 0, max: null),
      (name: '오크밀크로 변경', price: 500, max: null),
    ],
  ),
];

/// 선택한 옵션과 수량, 메뉴 수량. 금액은 PL MNU-05 를 따른다.
class SamplePick {
  SamplePick(this.sets)
    : _counts = [for (final set in sets) List.filled(set.options.length, 0)];

  /// [picked] 를 선택한 채로 시작한다.
  SamplePick.from(this.sets, List<SamplePicked> picked)
    : _counts = [
        for (final set in sets)
          [
            for (final option in set.options)
              picked
                      .where((p) => p.name == option.name)
                      .map((p) => p.count ?? 1)
                      .firstOrNull ??
                  0,
          ],
      ];

  static const maxCount = 20;

  final List<SampleOptionSet> sets;
  final List<List<int>> _counts;
  int count = 1;

  /// 0 이면 선택하지 않은 것이다.
  int countOf(int set, int option) => _counts[set][option];

  /// 라디오는 하나만 켜고, 체크박스는 켜고 끈다. 켜면 수량이 1 이다.
  void toggle(int set, int option) {
    final now = _counts[set];
    if (!sets[set].many) now.fillRange(0, now.length, 0);
    now[option] = sets[set].many && now[option] > 0 ? 0 : 1;
  }

  void setCount(int set, int option, int to) =>
      _counts[set][option] = to.clamp(0, sets[set].options[option].max!);

  /// 필수 묶음을 모두 선택했는지.
  bool get ready => [
    for (final (i, set) in sets.indexed)
      if (set.required) _counts[i].any((n) => n > 0),
  ].every((picked) => picked);

  /// 선택한 옵션. 묶음과 옵션의 순서를 따른다.
  List<SamplePicked> get picked => [
    for (final (i, set) in sets.indexed)
      for (final (j, o) in set.options.indexed)
        if (_counts[i][j] case final n && > 0)
          (name: o.name, price: o.price, count: o.max == null ? null : n),
  ];

  /// (적용 가격 + 옵션에 더하는 금액) × 수량.
  int total(int price) => (price + optionTotal(picked)) * count;
}
