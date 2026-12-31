import '../store/store_models.dart' show Json;

/// 줄의 옵션 하나. 같은 옵션이란 옵션과 옵션 수량이 모두 같은 것이다(S-MDCART).
class CartOption {
  const CartOption({
    required this.productOptionId,
    required this.optionName,
    required this.quantity,
    this.addedAmount,
  });

  CartOption.fromJson(Json j)
    : productOptionId = j['productOptionId'] as int,
      optionName = j['optionName'] as String,
      quantity = j['quantity'] as int,
      addedAmount = j['addedAmount'] as int?;

  CartOption.fromDevice(Json j)
    : productOptionId = j['productOptionId'] as int,
      optionName = j['optionName'] as String,
      quantity = j['quantity'] as int,
      addedAmount = null;

  final int productOptionId;
  final String optionName;
  final int quantity;

  /// 이 옵션이 메뉴 1개에 더하는 금액(MNU-05). 서버가 셈하지 못했거나 기기 값이면 null.
  final int? addedAmount;

  Json toInput() => {'productOptionId': productOptionId, 'quantity': quantity};

  Json toDevice() => {...toInput(), 'optionName': optionName};
}

/// 장바구니 줄에 걸린 것. 옵션 문제만 장바구니에서 보이고, 품절 · 가격은 결제 전 확인이 본다.
enum CartIssue {
  /// 점포가 판매를 멈춘 옵션(다시 켜면 되돌아온다).
  optionUnavailable('OPTION_UNAVAILABLE'),

  /// 필수 묶음이 비었거나 옵션 수량이 넘쳤다.
  optionInvalid('OPTION_INVALID');

  const CartIssue(this.code);

  final String code;

  static CartIssue? of(Object? code) =>
      values.where((i) => i.code == code).firstOrNull;
}

/// 메뉴 한 줄.
class CartLine {
  const CartLine({
    this.cartItemId,
    required this.productId,
    required this.productName,
    required this.quantity,
    this.priceAmount,
    this.listPriceAmount,
    required this.options,
    this.lineAmount,
    this.issues = const [],
  });

  CartLine.fromJson(Json j)
    : cartItemId = j['cartItemId'] as int?,
      productId = j['productId'] as int,
      productName = j['productName'] as String,
      quantity = j['quantity'] as int,
      priceAmount = j['priceAmount'] as int?,
      listPriceAmount = j['listPriceAmount'] as int?,
      options = [
        for (final o in j['options'] as List) CartOption.fromJson(o as Json),
      ],
      lineAmount = j['lineAmount'] as int?,
      issues = [for (final i in j['issues'] as List) ?CartIssue.of(i)];

  CartLine.fromDevice(Json j)
    : cartItemId = null,
      productId = j['productId'] as int,
      productName = j['productName'] as String,
      quantity = j['quantity'] as int,
      priceAmount = null,
      listPriceAmount = null,
      options = [
        for (final o in j['options'] as List) CartOption.fromDevice(o as Json),
      ],
      lineAmount = null,
      issues = const [];

  /// 회원 장바구니의 줄 번호. 비회원이면 null 이고 줄은 순서로 가른다.
  final int? cartItemId;
  final int productId;
  final String productName;
  final int quantity;

  /// 지금 적용 가격(원). 기기 값이면 null(가격은 저장하지 않는다).
  final int? priceAmount;

  /// 할인가가 있을 때 취소선으로 보일 판매가.
  final int? listPriceAmount;
  final List<CartOption> options;

  /// (가격 + 옵션 금액) × 수량. 걸린 것이 있으면 null.
  final int? lineAmount;
  final List<CartIssue> issues;

  /// 메뉴와 옵션 · 옵션 수량이 모두 같은지(S-MDCART).
  bool sameAs(int productId, List<CartOption> options) {
    if (productId != this.productId || options.length != this.options.length) {
      return false;
    }
    final mine = {for (final o in this.options) o.productOptionId: o.quantity};
    return options.every((o) => mine[o.productOptionId] == o.quantity);
  }

  CartLine withQuantity(int quantity) => CartLine(
    productId: productId,
    productName: productName,
    quantity: quantity,
    options: options,
  );

  Json toDevice() => {
    'productId': productId,
    'productName': productName,
    'quantity': quantity,
    'options': [for (final o in options) o.toDevice()],
  };
}

/// 장바구니(API `CartDto`). 기기 장바구니도 같은 모양으로 들고, 가격은 서버에 물어 채운다.
class Cart {
  const Cart({
    this.storeId,
    this.lines = const [],
    this.totalAmount,
    this.notices = const [],
  });

  Cart.fromJson(Json j)
    : storeId = j['storeId'] as int?,
      lines = [
        for (final l in j['lines'] as List) CartLine.fromJson(l as Json),
      ],
      totalAmount = j['totalAmount'] as int?,
      notices = [
        for (final n in j['notices'] as List) (n as Json)['message'] as String,
      ];

  static const empty = Cart();

  /// 비었으면 null.
  final int? storeId;

  /// 최근 담은 줄이 위.
  final List<CartLine> lines;

  /// 줄 금액 합계. 셈할 수 없는 줄이 있으면 null.
  final int? totalAmount;

  /// 서버가 정리하고 알릴 문구(지워진 메뉴 · 옵션, 로그인 때 바꿈 등).
  final List<String> notices;

  bool get isEmpty => lines.isEmpty;

  /// 머리줄 장바구니 숫자 · [장바구니 보기]의 수량 — 담긴 메뉴 수량의 합.
  int get count => lines.fold(0, (sum, l) => sum + l.quantity);

  /// 알릴 것을 바꾼 같은 장바구니.
  Cart withNotices(List<String> notices) => Cart(
    storeId: storeId,
    lines: lines,
    totalAmount: totalAmount,
    notices: notices,
  );

  /// 알린 뒤의 같은 장바구니.
  Cart get quiet => withNotices(const []);

  /// 가격을 아직 받지 못한 줄이 있다(기기 값, 연결 실패).
  bool get unpriced => lines.any((l) => l.priceAmount == null);

  /// 기기 장바구니로 저장할 값과 서버로 보낼 값(`DeviceCartDto`).
  Json toDevice() => {
    'storeId': isEmpty ? null : storeId,
    'lines': [for (final l in lines) l.toDevice()],
  };
}
