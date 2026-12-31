import 'dart:math';

import 'store_models.dart';

/// 메뉴 상세에서 선택한 옵션과 수량, 그 금액(MNU-04 · 05 · 07 · 10).
/// 옵션마다 수량을 저장하고 0 이면 선택하지 않은 것이다. 수량이 없는 옵션은 0 · 1 이다.
class OptionPick {
  OptionPick(this.sets)
    : _qty = [
        for (final s in sets)
          {
            for (final o in s.options)
              // 품절인 기본 선택은 선택하지 않은 채로 시작한다(MNU-10).
              o.id: o.isDefault && !o.isSoldOut ? (o.defaultQuantity ?? 1) : 0,
          },
      ];

  /// 장바구니 줄의 옵션을 선택한 채로 연다(옵션변경, S-CEOPTC). 메뉴에 없거나 지금 선택할 수 없는(일시품절) 옵션은
  /// 선택하지 않은 채로 연다 — 선택된 채로 두면 해제할 수 없다.
  OptionPick.picked(this.sets, Map<int, int> picked)
    : _qty = [
        for (final s in sets)
          {
            for (final o in s.options)
              o.id: o.isSoldOut ? 0 : picked[o.id] ?? 0,
          },
      ];

  static const maxCount = 20;

  final List<OptionSet> sets;
  final List<Map<int, int>> _qty;

  /// 메뉴 수량(1 ~ 20).
  int count = 1;

  int qtyOf(int set, MenuOption o) => _qty[set][o.id]!;

  /// 라디오 · 체크박스를 눌렀을 때.
  void toggle(int set, MenuOption o) {
    if (o.isSoldOut) return;
    final s = sets[set];
    if (qtyOf(set, o) > 0) {
      // 필수 라디오와 기본 수량이 있는 옵션은 선택한 것을 해제하지 않는다(MNU-07).
      if (!s.isMultiple && s.isRequired || o.defaultQuantity != null) return;
      _qty[set][o.id] = 0;
      return;
    }
    if (!s.isMultiple) _qty[set].updateAll((_, _) => 0);
    _qty[set][o.id] = o.defaultQuantity ?? 1;
  }

  /// 옵션 수량 −/+ 를 누를 수 있는지. 최대 수량 위로 가지 않고, 기본 수량이 있는 옵션 · 필수 라디오는
  /// − 로 1 밑(선택 해제)으로 가지 않는다 — 줄을 눌렀을 때(toggle)와 같은 규칙이다.
  bool canStep(int set, MenuOption o, int delta) {
    if (o.isSoldOut || o.maxQuantity == null) return false;
    final qty = qtyOf(set, o);
    if (delta > 0) return qty < o.maxQuantity!;
    final s = sets[set];
    final floor = o.defaultQuantity != null || (!s.isMultiple && s.isRequired)
        ? 1
        : 0;
    return qty - 1 >= floor;
  }

  void step(int set, MenuOption o, int delta) {
    if (!canStep(set, o, delta)) return;
    final qty = qtyOf(set, o);
    // 0 에서 올리면 줄을 눌렀을 때처럼 기본 수량부터 시작한다.
    final next = qty == 0 ? (o.defaultQuantity ?? 1) : qty + delta;
    // 하나만 선택하는 SET 은 한 옵션만 수량을 가진다.
    if (!sets[set].isMultiple) _qty[set].updateAll((_, _) => 0);
    _qty[set][o.id] = next;
  }

  /// 옵션 하나에 더하는 금액(MNU-05).
  static int extraOf(MenuOption o, int qty) {
    if (qty == 0) return 0;
    final base = o.defaultQuantity;
    if (o.maxQuantity == null || base == null) return o.extraPriceAmount;
    return max(0, qty - base) * o.extraPriceAmount;
  }

  int get optionsAmount => [
    for (var i = 0; i < sets.length; i++)
      for (final o in sets[i].options) extraOf(o, qtyOf(i, o)),
  ].fold(0, (a, b) => a + b);

  /// 선택한 옵션과 수량(장바구니에 넣을 값).
  List<(MenuOption, int)> get picks => [
    for (var i = 0; i < sets.length; i++)
      for (final o in sets[i].options)
        if (qtyOf(i, o) > 0) (o, qtyOf(i, o)),
  ];

  /// 필수선택 SET 을 모두 선택했는지.
  bool get requiredPicked => [
    for (var i = 0; i < sets.length; i++)
      !sets[i].isRequired || _qty[i].values.any((q) => q > 0),
  ].every((ok) => ok);

  /// [장바구니 담기] 금액 — (적용 가격 + 옵션 금액) × 수량(MNU-07).
  int total(int price) => (price + optionsAmount) * count;
}
