import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../store/store_models.dart' show Json;
import '../widgets/pay_box.dart' show PayMethod;
import 'cart_models.dart';

/// 앱 전체가 함께 보는 장바구니. 머리줄 숫자 · [장바구니 보기] · 장바구니 화면이 이 값을 그린다.
final cart = CartState();

/// 한 줄 최대 수량 · 장바구니 최대 줄 수 — 모든 점포에 같다(S-MDCART).
const maxLineQuantity = 20;
const maxCartLines = 20;

/// 서버와 같은 문구(S-MDCART).
const cappedMessage = '한 메뉴는 최대 20개까지 담을 수 있습니다.';
const fullMessage = '장바구니가 가득 찼습니다. 최대 20개 항목까지 담을 수 있습니다.';
const otherStoreMessage =
    '장바구니에는 같은 점포의 메뉴만 담을 수 있습니다. 이전에 담은 메뉴를 삭제하고, 선택한 메뉴를 장바구니에 담을까요?';

/// 장바구니에서 선택한 예상 픽업시간 · 요청사항 · 결제수단. 장바구니에 넣지 않고 앱을 끄기 전까지 기기 메모리에만 둔다
/// (S-PRTIME · S-PRNOTE). 장바구니의 점포가 바뀌거나 로그아웃하면 비운다.
///
/// 바꾸면 알린다 — 장바구니 화면이 둘 열려 있어도([메뉴추가] → [장바구니 보기]) 모두 같은 값을 보이고 보낸다.
class CheckoutChoice extends ChangeNotifier {
  int? _minutes;
  String? _note;
  PayMethod? _method;

  /// 선택한 때의 장바구니 점포.
  int? storeId;

  int? get minutes => _minutes;
  set minutes(int? v) => _change(() => _minutes = v);
  String? get note => _note;
  set note(String? v) => _change(() => _note = v);
  PayMethod? get method => _method;
  set method(PayMethod? v) => _change(() => _method = v);

  void _change(VoidCallback f) {
    f();
    notifyListeners();
  }

  void clear() {
    storeId = null;
    _change(() {
      _minutes = null;
      _note = null;
      _method = null;
    });
  }
}

/// [장바구니 담기] 결과. [otherStore] 면 다른 점포 메뉴가 있어 담지 않았다 — 물은 뒤 `replaceOtherStore` 로 다시 부른다.
typedef AddOutcome = ({bool otherStore, List<String> notices});

/// 장바구니(F-CRTEDT). 비회원은 기기에, 회원은 서버에 저장한다.
///
/// 열기 · 담기 · 고치기 · 회원 바뀜은 한 줄로 차례차례 처리한다 — 겹치면 늦게 온 응답이 기기 장바구니를 덮거나, 로그아웃한
/// 뒤에 앞 회원의 장바구니가 들어온다. 줄은 순서가 아니라 줄 자체로 가른다(회원은 줄 번호, 비회원은 메뉴 · 옵션).
class CartState extends ChangeNotifier {
  Cart _cart = Cart.empty;
  bool _member = false;

  /// 장바구니를 열 때 보일 알림. 숫자만 받으려고 열었어도 서버는 한 번만 알리므로 모아 둔다. 같은 문구는 한 번만 보인다.
  final _pending = <String>{};

  /// 하고 있는 마지막 작업. 끝나면 null 이다 — 미리 만든 빈 Future 에 이어 붙이지 않는다(다른 Zone 에서 만든 Future 는
  /// 위젯 시험의 가짜 시계에서 끝나지 않는다).
  Future<void>? _tail;

  Cart get value => _cart;
  int get count => _cart.count;

  /// 픽업시간 · 요청사항 · 결제수단(앱을 끄기 전까지).
  final choice = CheckoutChoice();

  bool _syncing = false;
  bool _unmoved = false;

  /// 로그인하며 기기 장바구니를 옮기고 서버 장바구니를 받는 중. 그동안 장바구니 화면은 불러오는 중이다.
  bool get syncing => _syncing;

  /// 회원인데 기기 장바구니를 아직 옮기지 못했다(연결 실패 등). 장바구니 화면은 [다시 불러오기]를 보이고 결제로 넘어가지 않는다.
  bool get unmoved => _unmoved;

  Future<T> _serial<T>(Future<T> Function() task) {
    final before = _tail;
    final run = before == null ? task() : before.then((_) => task());
    final tail = run.then<void>((_) {}, onError: (Object _) {});
    _tail = tail;
    tail.whenComplete(() {
      if (identical(_tail, tail)) _tail = null;
    });
    return run;
  }

  /// 앱을 시작했다. 숫자만 받고 실패는 넘긴다(장바구니를 열 때 다시 부른다).
  Future<void> start({required bool member}) => _serial(() async {
    _member = member;
    try {
      // 옮기며 받은 알림(장바구니를 바꿈 등)은 장바구니를 열 때 보인다.
      _pending.addAll(await _move());
      await _open();
    } on Object catch (e, st) {
      if (e is! ApiException) _report(e, st);
      if (!member) _set(await _readDevice());
    }
  });

  /// 로그인 · 로그아웃 · 탈퇴로 회원이 바뀌었다. 옮기는 동안 [syncing] 이다 — 차례를 기다리는 동안에도 켜 둔다.
  Future<void> memberChanged({required bool member}) {
    if (member != _member) {
      _syncing = true;
      notifyListeners();
    }
    return _serial(() async {
      try {
        await _memberChanged(member);
      } finally {
        _syncing = false;
        notifyListeners();
      }
    });
  }

  Future<void> _memberChanged(bool member) async {
    if (member == _member) return;
    _member = member;
    _pending.clear();
    _unmoved = false;
    _set(Cart.empty);
    if (!member) {
      // 로그아웃하면 선택도 비운다. 로그인은 비회원이 고른 값을 그대로 둔다(S-PYCHCK — 로그인 뒤 장바구니로 돌아옴).
      choice.clear();
      // 로그아웃하면 빈 장바구니로 시작한다. 서버 장바구니는 다음 로그인 때 다시 보인다.
      await _clearDevice();
      return;
    }
    List<String> moved = const [];
    try {
      moved = await _move();
    } on ApiException {
      // 옮기지 못했으면 기기에 유지하고, 장바구니를 열거나 담을 때 다시 옮긴다.
    }
    try {
      await _open();
    } on ApiException {
      // 숫자는 장바구니를 열 때 다시 받는다.
    }
    if (moved.isEmpty) return;
    if (appNav.isReady) {
      unawaited(appNav.alert(moved.join('\n')));
    } else {
      _pending.addAll(moved);
    }
  }

  /// 결제가 승인됐다 — 서버가 승인하며 회원 장바구니를 비웠다(S-OCDONE). 앱 표시만 맞춘다.
  void paid() {
    _pending.clear();
    choice.clear();
    _set(Cart.empty);
    // 앞서 보낸 열기의 늦은 응답이 비운 장바구니를 다시 채우지 않게 차례 끝에서 한 번 더 비운다.
    _serial(() async {
      _set(Cart.empty);
    });
  }

  /// 장바구니 화면을 열었다. 정리하고 알릴 문구까지 준다.
  Future<Cart> open() => _serial(() async {
    final moved = await _move();
    final opened = await _open();
    final all = {...moved, ..._pending, ...opened.notices}.toList();
    _pending.clear();
    return opened.withNotices(all);
  });

  /// 서버에 묻고 [_cart] 를 바꾼다. 서버가 정리하며 보낸 알림은 돌려주고, 장바구니를 열 때 보이도록 [_pending] 에도 넣는다.
  Future<Cart> _open() async {
    if (_member) {
      final c = _parse(await api.get('/pickup/me/cart'));
      _pending.addAll(c.notices);
      _set(c.quiet);
      return c;
    }
    final device = await _readDevice();
    if (device.isEmpty) return _set(Cart.empty);
    final checked = _parse(
      await api.post('/pickup/cart/check', device.toDevice()),
    );
    _pending.addAll(checked.notices);
    await _writeDevice(checked, touch: false);
    _set(checked.quiet);
    return checked;
  }

  /// [장바구니 담기](S-MDCART). 알림(합친 수량이 20을 넘음 등)은 돌려주기만 하고 장바구니를 열 때 다시 보이지 않는다.
  Future<AddOutcome> add({
    required int storeId,
    required int productId,
    required String productName,
    required int quantity,
    required List<CartOption> options,
    bool replaceOtherStore = false,
  }) => _serial(() async {
    if (_member) {
      // 옮기지 못한 기기 장바구니가 있으면 먼저 옮긴다 — 담은 뒤에 옮기면 서버가 기기 장바구니로 바꿔 담은 메뉴가 없어진다.
      // 옮기며 받은 알림은 장바구니를 열 때 보인다.
      _pending.addAll(await _move());
      try {
        final c = _parse(
          await api.post('/pickup/me/cart/items', {
            'storeId': storeId,
            'productId': productId,
            'quantity': quantity,
            'options': [for (final o in options) o.toInput()],
            if (replaceOtherStore) 'replaceOtherStore': true,
          }),
        );
        _set(c.quiet);
        return (otherStore: false, notices: c.notices);
      } on ApiException catch (e) {
        if (e.code != 'CART_OTHER_STORE') rethrow;
        return (otherStore: true, notices: const <String>[]);
      }
    }
    final device = await _readDevice();
    final other = !device.isEmpty && device.storeId != storeId;
    if (other && !replaceOtherStore) {
      return (otherStore: true, notices: const <String>[]);
    }
    final lines = other ? <CartLine>[] : [...device.lines];
    final at = lines.indexWhere((l) => l.sameAs(productId, options));
    var capped = false;
    if (at >= 0) {
      final found = lines.removeAt(at);
      final sum = found.quantity + quantity;
      capped = sum > maxLineQuantity;
      // 다시 담은 줄은 위로 올린다.
      lines.insert(0, found.withQuantity(sum.clamp(1, maxLineQuantity)));
    } else {
      if (lines.length >= maxCartLines) {
        throw const ApiException(409, fullMessage, code: 'CART_FULL');
      }
      lines.insert(
        0,
        CartLine(
          productId: productId,
          productName: productName,
          quantity: quantity.clamp(1, maxLineQuantity),
          options: options,
        ),
      );
    }
    final next = Cart(storeId: storeId, lines: lines);
    await _writeDevice(next);
    // 가격을 받은 뒤에 알린다 — 가격 없는 장바구니를 먼저 알리면 열려 있는 장바구니 화면이 연결 실패로 바뀐다.
    // 받지 못하면 담은 것은 저장돼 있으니 가격 없이 알리고 넘긴다(장바구니를 열 때 다시 묻는다).
    try {
      await _open();
    } on ApiException {
      _set(next);
    }
    return (
      otherStore: false,
      notices: capped ? const [cappedMessage] : const <String>[],
    );
  });

  /// 수량 −/+(S-CEQTYD).
  Future<Cart> changeQuantity(CartLine line, int quantity) => _change(
    line,
    member: (id) =>
        api.patch('/pickup/me/cart/items/$id', {'quantity': quantity}),
    device: (lines, i) {
      lines[i] = lines[i].withQuantity(quantity.clamp(1, maxLineQuantity));
      return null;
    },
  );

  /// [옵션변경](S-CEOPTC). 다른 줄과 메뉴 · 옵션이 같아지면 이 줄로 합친다(20까지).
  Future<Cart> changeOptions(CartLine line, List<CartOption> options) =>
      _change(
        line,
        member: (id) => api.put('/pickup/me/cart/items/$id/options', {
          'options': [for (final o in options) o.toInput()],
        }),
        device: (lines, i) {
          final mine = lines[i];
          final same = lines.indexWhere(
            (l) => !identical(l, mine) && l.sameAs(mine.productId, options),
          );
          final sum = mine.quantity + (same >= 0 ? lines[same].quantity : 0);
          lines[i] = CartLine(
            productId: mine.productId,
            productName: mine.productName,
            quantity: sum.clamp(1, maxLineQuantity),
            options: options,
          );
          if (same >= 0) lines.removeAt(same);
          return sum > maxLineQuantity ? cappedMessage : null;
        },
      );

  /// [삭제]. 바로 삭제한다(F-CRTEDT).
  Future<Cart> remove(CartLine line) => _change(
    line,
    member: (id) => api.delete('/pickup/me/cart/items/$id'),
    device: (lines, i) {
      lines.removeAt(i);
      return null;
    },
  );

  /// [line] 은 화면에 보인 줄이다. 그사이 그 줄이 없어졌으면(다른 곳에서 삭제 · 합침) 바꾸지 않고 지금 장바구니를 준다.
  Future<Cart> _change(
    CartLine line, {
    required Future<Object?> Function(int cartItemId) member,
    required String? Function(List<CartLine> lines, int index) device,
  }) => _serial(() async {
    if (_member) {
      final id = line.cartItemId;
      if (id == null) return _open();
      final c = _parse(await member(id));
      _set(c.quiet);
      return c;
    }
    final saved = await _readDevice();
    final lines = [...saved.lines];
    final i = lines.indexWhere((l) => l.sameAs(line.productId, line.options));
    if (i < 0) return _open();
    final notice = device(lines, i);
    final next = Cart(storeId: saved.storeId, lines: lines);
    await _writeDevice(next);
    if (next.isEmpty) return _set(Cart.empty);
    // 가격을 받은 뒤에 알린다. 받지 못하면 가격 없이 알리고(화면은 다시 시도) 실패를 올린다.
    final Cart priced;
    try {
      priced = await _open();
    } on ApiException {
      _set(next);
      rethrow;
    }
    _pending.removeAll(priced.notices);
    return priced.withNotices([?notice, ...priced.notices]);
  });

  /// 로그인한 회원에게 기기 장바구니를 옮긴다. 옮긴 뒤에만 기기 장바구니를 삭제한다(F-CRTEDT).
  Future<List<String>> _move() async {
    if (!_member) return const [];
    final device = await _readDevice();
    if (device.isEmpty) {
      _unmoved = false;
      return const [];
    }
    try {
      final c = _parse(await api.put('/pickup/me/cart', device.toDevice()));
      await _clearDevice();
      _unmoved = false;
      _set(c.quiet);
      return c.notices;
    } on ApiException catch (e) {
      _unmoved = true;
      // 서버가 요청을 거절한 것이 확실할 때만 버린다 — 요청 검사 실패(400)이거나, 서버 오류 코드를 붙인 4xx 다. 다시 보내도
      // 같아서 유지하면 회원 담기가 늘 먼저 옮기려다 막힌다. 그 밖(연결 실패 · 5xx · 점검 화면 · 앞단의 403 · 404 등)은
      // 서버로 옮기지 못한 것이라 유지하고 다시 옮긴다. 401 은 접속이 끝난 것이라 회원 쪽이 처리한다.
      final rejected =
          e.status == 400 ||
          (e.code != null &&
              e.status >= 400 &&
              e.status < 500 &&
              e.status != 401 &&
              e.status != 408 &&
              e.status != 429);
      if (!rejected) rethrow;
      await _clearDevice();
      _unmoved = false;
      // 버린 기기 장바구니에 맞춰 고른 값도 비운다 — 서버 장바구니 조회까지 실패해도 다른 점포 장바구니에 남지 않게.
      if (choice.storeId != null && choice.storeId != _cart.storeId) {
        choice.clear();
      }
      return const [];
    }
  }

  /// 응답 모양이 다르면 연결 실패처럼 다시 시도하게 하고 원인을 보고한다(StoreApi 와 같다).
  static Cart _parse(Object? res) {
    try {
      return Cart.fromJson(res! as Json);
    } catch (e, st) {
      _report(e, st);
      throw const ApiException(0, ApiClient.failMessage);
    }
  }

  static void _report(Object e, StackTrace st) => FlutterError.reportError(
    FlutterErrorDetails(exception: e, stack: st, library: 'CartState'),
  );

  Cart _set(Cart c) {
    _cart = c;
    // 장바구니의 점포가 바뀌면 그 점포에 맞춰 선택한 픽업시간 · 요청사항 · 결제수단을 비운다. 기기 장바구니를 아직 옮기지
    // 못했으면(서버의 예전 장바구니가 잠깐 보임) 비우지 않는다 — 옮기고 나면 같은 점포로 돌아온다.
    if (!c.isEmpty && c.storeId != choice.storeId && !_unmoved) {
      choice.clear();
      choice.storeId = c.storeId;
    }
    notifyListeners();
    return c;
  }

  // 기기 장바구니(비회원). 마지막으로 바꾼 때부터 7일이 지나면 삭제한다.

  static const _key = 'cart.device';
  static const keepFor = Duration(days: 7);

  static Future<Cart> _readDevice() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return Cart.empty;
    try {
      final j = jsonDecode(raw) as Json;
      final at = DateTime.parse(j['updatedAt'] as String);
      if (DateTime.now().difference(at) > keepFor) {
        await prefs.remove(_key);
        return Cart.empty;
      }
      final lines = [
        for (final l in j['lines'] as List) CartLine.fromDevice(l as Json),
      ];
      return Cart(
        storeId: lines.isEmpty ? null : j['storeId'] as int?,
        lines: lines,
      );
    } on Object {
      // 앞 버전이 저장한 모양을 읽지 못하면 버린다.
      await prefs.remove(_key);
      return Cart.empty;
    }
  }

  /// [touch] 면 마지막으로 바꾼 때를 지금으로 한다. 서버가 정리한 줄로 다시 저장할 때는 그대로 둔다.
  static Future<void> _writeDevice(Cart c, {bool touch = true}) async {
    final prefs = await SharedPreferences.getInstance();
    if (c.isEmpty) {
      await prefs.remove(_key);
      return;
    }
    var at = DateTime.now();
    if (!touch) {
      final raw = prefs.getString(_key);
      final before = raw == null
          ? null
          : (jsonDecode(raw) as Json)['updatedAt'];
      if (before is String) at = DateTime.parse(before);
    }
    await prefs.setString(
      _key,
      jsonEncode({...c.toDevice(), 'updatedAt': at.toIso8601String()}),
    );
  }

  static Future<void> _clearDevice() async =>
      (await SharedPreferences.getInstance()).remove(_key);

  /// 시험에서 앞 시험의 값을 지운다.
  @visibleForTesting
  void reset() {
    _cart = Cart.empty;
    _member = false;
    _syncing = false;
    _unmoved = false;
    choice.clear();
    _pending.clear();
    _tail = null;
  }
}
