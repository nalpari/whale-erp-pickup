import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../store/store_models.dart' show Json;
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

/// [장바구니 담기] 결과. [otherStore] 면 다른 점포 메뉴가 있어 담지 않았다 — 물은 뒤 `replaceOtherStore` 로 다시 부른다.
typedef AddOutcome = ({bool otherStore, List<String> notices});

/// 장바구니(F-CRTEDT). 비회원은 기기에, 회원은 서버에 담는다.
///
/// 비회원 줄은 줄 번호가 없어 화면에 보인 순서(= 기기에 저장한 순서)로 가른다. 기기 장바구니는 서버가 정리한 줄로 다시 저장해
/// 두 순서를 맞춘다.
class CartState extends ChangeNotifier {
  Cart _cart = Cart.empty;
  bool _member = false;

  /// 장바구니를 열 때 보일 알림. 숫자만 받으려고 열었어도 서버는 한 번만 알리므로 모아 둔다. 같은 문구는 한 번만 보인다.
  final _pending = <String>{};

  /// 바꿀 때마다 올린다. 그사이 바뀌었으면 앞서 보낸 열기의 결과로 기기 장바구니를 덮지 않는다.
  int _version = 0;
  Future<List<String>>? _moving;

  Cart get value => _cart;
  int get count => _cart.count;

  /// 앱을 시작했다. 숫자만 받고 실패는 넘긴다(장바구니를 열 때 다시 부른다).
  Future<void> start({required bool member}) async {
    _member = member;
    try {
      await _open();
    } on ApiException {
      if (!member) _set(await _readDevice());
    }
  }

  /// 로그인 · 로그아웃 · 탈퇴로 회원이 바뀌었다.
  Future<void> memberChanged({required bool member}) async {
    if (member == _member) return;
    _member = member;
    _version++;
    _pending.clear();
    _set(Cart.empty);
    if (!member) {
      // 로그아웃하면 빈 장바구니로 시작한다. 서버 장바구니는 다음 로그인 때 다시 보인다.
      await _clearDevice();
      return;
    }
    try {
      final notices = await _move();
      await _open();
      if (notices.isNotEmpty && appNav.isReady) {
        _pending.removeWhere(notices.contains);
        unawaited(appNav.alert(notices.join('\n')));
      }
    } on ApiException {
      // 옮기지 못했으면 기기에 유지하고 장바구니를 열 때 다시 옮긴다.
    }
  }

  /// 장바구니 화면을 열었다. 정리하고 알릴 문구까지 준다.
  Future<Cart> open() async {
    final notices = await _move();
    final opened = await _open();
    final all = {...notices, ..._pending}.toList();
    _pending.clear();
    return Cart(
      storeId: opened.storeId,
      lines: opened.lines,
      totalAmount: opened.totalAmount,
      notices: all,
    );
  }

  Future<Cart> _open() async {
    if (_member) return _setServer(await api.get('/pickup/me/cart'));
    final device = await _readDevice();
    if (device.isEmpty) return _set(Cart.empty);
    final since = _version;
    final checked = _parse(
      await api.post('/pickup/cart/check', device.toDevice()),
    );
    _pending.addAll(checked.notices);
    // 그사이 담았으면 덮지 않는다 — 담은 쪽이 다시 묻는다.
    if (since == _version) await _writeDevice(checked, touch: false);
    return _set(checked.quiet);
  }

  /// [장바구니 담기](S-MDCART).
  Future<AddOutcome> add({
    required int storeId,
    required int productId,
    required String productName,
    required int quantity,
    required List<CartOption> options,
    bool replaceOtherStore = false,
  }) async {
    _version++;
    if (_member) {
      try {
        final res = await api.post('/pickup/me/cart/items', {
          'storeId': storeId,
          'productId': productId,
          'quantity': quantity,
          'options': [for (final o in options) o.toInput()],
          if (replaceOtherStore) 'replaceOtherStore': true,
        });
        final added = _setServer(res);
        return (otherStore: false, notices: added.notices);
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
          quantity: quantity,
          options: options,
        ),
      );
    }
    final next = Cart(storeId: storeId, lines: lines);
    await _writeDevice(next);
    _set(next);
    await _priceQuietly();
    return (
      otherStore: false,
      notices: capped ? const [cappedMessage] : const <String>[],
    );
  }

  /// 수량 −/+(S-CEQTYD).
  Future<Cart> changeQuantity(int index, int quantity) => _change(
    index,
    member: (id) =>
        api.patch('/pickup/me/cart/items/$id', {'quantity': quantity}),
    device: (lines) => lines[index] = lines[index].withQuantity(quantity),
  );

  /// [옵션변경](S-CEOPTC). 다른 줄과 메뉴 · 옵션이 같아지면 이 줄로 합친다(20까지).
  Future<Cart> changeOptions(int index, List<CartOption> options) => _change(
    index,
    member: (id) => api.put('/pickup/me/cart/items/$id/options', {
      'options': [for (final o in options) o.toInput()],
    }),
    device: (lines) {
      final line = lines[index];
      final same = lines.indexWhere(
        (l) => l != line && l.sameAs(line.productId, options),
      );
      final sum = line.quantity + (same >= 0 ? lines[same].quantity : 0);
      lines[index] = CartLine(
        productId: line.productId,
        productName: line.productName,
        quantity: sum.clamp(1, maxLineQuantity),
        options: options,
      );
      if (same >= 0) lines.removeAt(same);
      return sum > maxLineQuantity ? cappedMessage : null;
    },
  );

  /// [삭제]. 바로 삭제한다(F-CRTEDT).
  Future<Cart> remove(int index) => _change(
    index,
    member: (id) => api.delete('/pickup/me/cart/items/$id'),
    device: (lines) => lines.removeAt(index),
  );

  Future<Cart> _change(
    int index, {
    required Future<Object?> Function(int cartItemId) member,
    required Object? Function(List<CartLine> lines) device,
  }) async {
    _version++;
    if (_member) {
      final res = await member(_cart.lines[index].cartItemId!);
      return _setServer(res);
    }
    final saved = await _readDevice();
    final lines = [...saved.lines];
    final notice = device(lines);
    final next = Cart(storeId: saved.storeId, lines: lines);
    await _writeDevice(next);
    _set(next);
    if (next.isEmpty) return Cart.empty;
    final priced = await _open();
    return Cart(
      storeId: priced.storeId,
      lines: priced.lines,
      totalAmount: priced.totalAmount,
      notices: [if (notice is String) notice],
    );
  }

  /// 기기에 담은 뒤 가격을 채운다. 실패해도 담은 것은 저장돼 있어 넘긴다.
  Future<void> _priceQuietly() async {
    try {
      await _open();
    } on ApiException {
      return;
    }
  }

  /// 로그인한 회원에게 기기 장바구니를 옮긴다. 옮긴 뒤에만 기기 장바구니를 삭제한다(F-CRTEDT).
  Future<List<String>> _move() {
    if (!_member) return Future.value(const []);
    return _moving ??= () async {
      try {
        final device = await _readDevice();
        if (device.isEmpty) return const <String>[];
        try {
          final res = _parse(
            await api.put('/pickup/me/cart', device.toDevice()),
          );
          await _clearDevice();
          _set(res.quiet);
          return res.notices;
        } on ApiException catch (e) {
          // 서버가 받을 수 없는 기기 값(400 등)은 다시 보내도 같으니 버린다. 연결 실패 · 서버 오류는 유지하고 다시 옮긴다.
          if (e.status == 0 || e.status >= 500 || e.status == 401) rethrow;
          await _clearDevice();
          return const <String>[];
        }
      } finally {
        _moving = null;
      }
    }();
  }

  /// 응답 모양이 다르면 연결 실패처럼 다시 시도하게 하고 원인을 보고한다(StoreApi 와 같다).
  static Cart _parse(Object? res) {
    try {
      return Cart.fromJson(res! as Json);
    } catch (e, st) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: e, stack: st, library: 'CartState'),
      );
      throw const ApiException(0, ApiClient.failMessage);
    }
  }

  Cart _setServer(Object? res) {
    final c = _parse(res);
    _pending.addAll(c.notices);
    _set(c.quiet);
    return c;
  }

  Cart _set(Cart c) {
    _cart = c;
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
    _pending.clear();
    _version++;
    _moving = null;
  }
}
