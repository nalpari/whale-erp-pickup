import 'dart:async';

import 'package:flutter/material.dart';

import 'package:geolocator/geolocator.dart';

import '../api/api_client.dart';
import '../home/home_location.dart';
import '../home/home_models.dart' show distanceParts;
import '../member/member_scope.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../store/store_info_screen.dart' show openStoreMap;
import '../store/store_models.dart';
import '../store/store_widgets.dart' show Loading;
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/cart_section.dart';
import '../widgets/choice_box.dart';
import '../widgets/empty_view.dart';
import '../widgets/format.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/note_sheet.dart';
import '../widgets/pay_box.dart';
import '../widgets/product_tiles.dart';
import '../widgets/select_box.dart';
import '../widgets/store_list.dart' show InfoButton;
import 'cart_models.dart';
import 'cart_state.dart';
import 'order_api.dart';
import 'payment_api.dart';
import 'payment_screen.dart';

/// 장바구니(F-CRTEDT) — 점포 · 담은 메뉴(수량 · 옵션변경 · 삭제) · [메뉴추가] · 예상 픽업시간 · 요청사항(F-PCKREQ) · 결제수단과
/// [결제하기](F-PAYMNT · S-PYCHCK)와 결제(S-PYAPPR · S-PYFAIL).
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  /// 처음 열기를 마쳤는지. 그 뒤로는 늘 [cart] 의 지금 값을 그린다 — [메뉴추가]로 다녀와도 최신이다.
  bool _opened = false;

  /// 받은 점포 정보와 그 점포 번호. 장바구니 점포와 같을 때만 보인다.
  ({int id, StoreInfo info})? _info;
  int? _infoOf;

  /// 메뉴에 옵션 SET 이 있는지(점포 번호 · 메뉴 번호). 옵션 없이 담은 줄도 메뉴에 옵션이 있으면 [옵션변경]을 보인다.
  final _hasOptions = <(int, int), bool>{};
  ApiException? _error;
  bool _busy = false;

  /// 예상 픽업시간 · 요청사항 · 결제수단. 장바구니에 넣지 않고 앱을 끄기 전까지 `cart.choice` 에 둔다(S-PRTIME · S-PRNOTE).
  /// [메뉴추가]로 다녀오거나 장바구니를 나갔다 와도 유지된다.
  int? get _minutes => cart.choice.minutes;
  set _minutes(int? v) => cart.choice.minutes = v;
  String? get _note => cart.choice.note;
  set _note(String? v) => cart.choice.note = v;
  PayMethod? get _method => cart.choice.method;
  set _method(PayMethod? v) => cart.choice.method = v;

  /// 점포의 도착 최소 시간 — 결제 전 확인이 알려 준다. 모르면 여섯 칸을 모두 보인다.
  ({int storeId, int min})? _min;

  /// 결제 전 확인이 줄에 붙인 표시(줄 번호 → 「일시품절」 등). 장바구니를 고치면 지운다.
  Map<int, String> _checked = const {};
  final _timeKey = GlobalKey();
  final _payKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    cart.addListener(_onCart);
    cart.choice.addListener(_onChoice);
    homeLocation.addListener(_onPlace);
    _load();
  }

  @override
  void dispose() {
    cart.removeListener(_onCart);
    cart.choice.removeListener(_onChoice);
    homeLocation.removeListener(_onPlace);
    super.dispose();
  }

  /// 다른 장바구니 화면에서 선택을 바꿨다. 줄 표시(`_checked`)는 그대로 둔 채 다시 그린다.
  void _onChoice() {
    if (mounted) setState(() {});
  }

  /// 기준 위치가 바뀌면 거리 · 도보 시간을 다시 그린다.
  void _onPlace() {
    if (mounted) setState(() {});
  }

  void _onCart() {
    if (!mounted) return;
    // 장바구니가 바뀌면 결제 전 확인이 붙인 옛 표시는 지운다([메뉴추가]로 담음 등).
    setState(() => _checked = const {});
    unawaited(_loadInfo());
    unawaited(_loadOptions());
  }

  Future<void> _load() async {
    try {
      final c = await cart.open();
      if (!mounted) return;
      setState(() {
        _opened = true;
        _error = null;
      });
      await _loadInfo();
      unawaited(_loadOptions());
      await _tell(c.notices);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } on Object catch (e, st) {
      _report(e, st);
      if (mounted) {
        setState(() => _error = const ApiException(0, ApiClient.failMessage));
      }
    }
  }

  /// 점포가 바뀔 때만 점포 정보를 다시 읽는다. 읽지 못하면 점포 줄만 빼고 장바구니는 그대로 보인다.
  Future<void> _loadInfo() async {
    final id = cart.value.storeId;
    if (id == null || id == _infoOf) return;
    _infoOf = id;
    try {
      final info = await StoreApi.info(id);
      if (!mounted) return;
      setState(() {
        _info = (id: id, info: info);
        // 장바구니를 열 때부터 고를 수 있는 픽업시간만 보인다. 결제 전 확인이 새로 알려 주면 그 값이 먼저다.
        if (info.minPickupMinutes case final min? when _min?.storeId != id) {
          _min = (storeId: id, min: min);
          if ((_minutes ?? min) < min) _minutes = null;
        }
      });
    } on ApiException {
      if (_infoOf == id) _infoOf = null;
    }
  }

  /// 옵션 없이 담은 줄의 메뉴에 옵션 SET 이 있는지 묻는다(S-CEOPTC — [옵션변경]은 옵션이 있는 메뉴에만). 실패하면 보이지 않는다.
  Future<void> _loadOptions() async {
    final storeId = cart.value.storeId;
    if (storeId == null) return;
    for (final line in cart.value.lines) {
      final key = (storeId, line.productId);
      if (line.options.isNotEmpty || _hasOptions.containsKey(key)) continue;
      _hasOptions[key] = false;
      try {
        final menu = await StoreApi.menu(storeId, line.productId);
        if (!mounted) return;
        setState(() => _hasOptions[key] = menu.optionSets.isNotEmpty);
      } on ApiException {
        _hasOptions.remove(key);
      }
    }
  }

  /// 정리한 것 · 합친 것을 한 번에 알린다(F-CRTEDT).
  Future<void> _tell(List<String> notices) async {
    if (notices.isEmpty || !mounted) return;
    await appNav.alert(notices.join('\n'));
  }

  /// 고친다. 실패하면 알리고 다시 연다.
  Future<void> _run(Future<Cart> Function() change) async {
    setState(() {
      _busy = true;
      _checked = const {};
    });
    try {
      final c = await change();
      await _tell(c.notices);
    } on Object catch (e, st) {
      if (!mounted) return;
      if (e is! ApiException) _report(e, st);
      await appNav.alert(e is ApiException ? e.message : ApiClient.failMessage);
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static void _report(Object e, StackTrace st) => FlutterError.reportError(
    FlutterErrorDetails(exception: e, stack: st, library: 'CartScreen'),
  );

  Future<void> _changeOptions(Cart c, CartLine line) async {
    final options = await appNav.push<List<CartOption>>(
      AppScreen.optionChange,
      args: (storeId: c.storeId!, line: line),
    );
    if (options == null || !mounted) return;
    await _run(() => cart.changeOptions(line, options));
  }

  /// 선택할 수 있는 예상 픽업시간 — 여섯 칸 중 점포의 도착 최소 시간 이상(F-PCKREQ).
  List<int> _choices(int storeId) {
    final min = _min?.storeId == storeId ? _min!.min : 0;
    return [
      for (final m in pickupMinutes)
        if (m >= min) m,
    ];
  }

  Future<void> _chooseNote() async {
    final member = MemberScope.read(context).value != null;
    var recent = const <RecentNote>[];
    // 최근 요청사항은 회원만 있다(S-PRNOTE). 비회원은 직접 입력만 한다.
    if (member) {
      setState(() => _busy = true);
      try {
        recent = await OrderApi.recentNotes();
      } on ApiException catch (e) {
        // 접속이 끝났으면 회원 쪽이 홈으로 옮기고 알리니 시트를 열지 않는다.
        if (e.status == 401) return;
        // 최근 목록을 받지 못해도 직접 입력은 할 수 있게 시트를 연다.
        appNav.toast(e.message);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
    if (!mounted) return;
    final note = await chooseNote(
      [for (final r in recent) r.note],
      selected: _note,
      // 서버에서 삭제한 뒤에만 시트에서 뺀다. 실패하면 그대로 두고 알린다.
      onDelete: (text) async {
        final id = recent.firstWhere((r) => r.note == text).requestNoteId;
        try {
          await OrderApi.deleteNote(id);
          return true;
        } on ApiException catch (e) {
          appNav.toast(e.message);
          return false;
        }
      },
    );
    // 「요청사항 없음」은 빈 글로 온다.
    if (note != null && mounted) {
      setState(() => _note = note.isEmpty ? null : note);
    }
  }

  /// 선택하지 않은 것을 알리고 그 영역으로 옮긴다(S-PRTIME · S-PYAPPR).
  Future<void> _ask(String message, GlobalKey section) async {
    await appNav.alert(message);
    await _moveTo(section);
  }

  /// 그 영역이 보이게 옮긴다.
  Future<void> _moveTo(GlobalKey section) async {
    final at = section.currentContext;
    if (at == null || !at.mounted) return;
    await Scrollable.ensureVisible(
      at,
      duration: AppMotion.move(at, AppMotion.travel),
      curve: AppMotion.travelCurve,
    );
  }

  /// [결제하기](S-PYCHCK) — 앱이 먼저 선택을 확인하고, 서버가 점포 · 메뉴 · 가격을 다시 확인한 뒤 취소 제한 동의를 받는다.
  Future<void> _pay() async {
    // 확인 · 주문 만들기를 기다리는 동안 다시 눌러도 한 번만 보낸다.
    if (_busy) return;
    if (_minutes == null) {
      return _ask('예상 픽업시간이 선택되지 않았습니다.', _timeKey);
    }
    if (_method == null) return _ask('결제수단이 선택되지 않았습니다.', _payKey);
    // 비회원은 로그인한 뒤 장바구니로 돌아온다. 선택한 값은 그대로다(S-PYCHCK).
    if (MemberScope.read(context).value == null) {
      await appNav.push<bool>(AppScreen.login);
      return;
    }
    // 로그인하며 기기 장바구니를 옮기는 중이거나 옮기지 못했으면 결제로 넘어가지 않는다.
    if (cart.syncing || cart.unmoved) return;
    setState(() => _busy = true);
    try {
      final sent = cart.value;
      final request = OrderApi.requestOf(sent, minutes: _minutes!, note: _note);
      final check = await OrderApi.check(request);
      if (!mounted) return;
      if (!check.isOrderable) return await _checkFailed(check, sent);
      // 통과했으니 앞 확인이 붙인 표시는 지운다.
      setState(() {
        _busy = false;
        _min = (storeId: sent.storeId!, min: check.minPickupMinutes);
        _checked = const {};
      });
      final agreed = await appNav.popup(
        title: '점포가 접수하면 앱에서 취소할 수 없습니다',
        ok: '동의하고 결제',
      );
      if (!agreed || !mounted) return;
      await _order(sent, request);
    } on ApiException catch (e) {
      // 접속이 끝났으면 회원 쪽이 홈에서 알리니 여기서 다시 알리지 않는다.
      if (mounted && e.status != 401) await appNav.alert(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// [동의하고 결제] — 결제 대기 주문을 만들고 결제 화면을 연다(S-PYCHCK · S-PYAPPR). 동의한 사이 바뀐 것이 있으면
  /// 서버가 다시 막고 확인 결과를 준다.
  Future<void> _order(Cart sent, Map<String, dynamic> request) async {
    setState(() => _busy = true);
    final ({int orderId, int paymentAmount}) created;
    try {
      created = await PaymentApi.create(request);
    } on OrderCheckFailed catch (e) {
      if (mounted) await _checkFailed(e.check, sent);
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    final exit = await appNav.push<PaymentExit>(
      AppScreen.payment,
      args: (
        orderId: created.orderId,
        method: _method!,
        summary: (
          // 같은 점포의 정보일 때만 쓴다. 받지 못했으면 주문완료에서 「매장」 줄을 숨긴다.
          storeName: _info?.id == sent.storeId ? _info!.info.name : '',
          firstMenu: sent.lines.first.productName,
          count: sent.count,
          amount: created.paymentAmount,
        ),
      ),
    );
    if (!mounted) return;
    // [다른 수단으로 결제] — 결제수단 선택을 풀고 그 영역으로 옮긴다(S-PYFAIL). 예상 픽업시간은 유지한다.
    if (exit == PaymentExit.otherMethod) {
      setState(() => _method = null);
      // 알림 없이 바로 옮긴다. [결제하기]의 안내는 그대로다.
      await _moveTo(_payKey);
    }
  }

  /// 결제 전 확인에 걸렸다 — 걸린 것을 한 번에 알리고, 장바구니를 다시 열어 가격 · 지워진 메뉴를 바로잡고, 줄에 표시한다.
  Future<void> _checkFailed(OrderCheck check, Cart sent) async {
    final timeGone = check.issues.contains('PICKUP_MINUTES_UNAVAILABLE');
    setState(() {
      _min = (storeId: sent.storeId!, min: check.minPickupMinutes);
      if (timeGone) _minutes = null;
    });
    // 실패해도 확인 결과는 알린다.
    var notices = const <String>[];
    try {
      notices = (await cart.open()).notices;
    } on Object catch (e, st) {
      // 다음에 열 때 다시 바로잡는다.
      if (e is! ApiException) _report(e, st);
    }
    if (!mounted) return;
    // 다시 열면 장바구니가 바뀌어 표시가 지워지므로 그 뒤에 붙인다.
    setState(() {
      _busy = false;
      _checked = {
        for (final (i, l) in check.lines.indexed)
          if (i < sent.lines.length && sent.lines[i].cartItemId != null)
            sent.lines[i].cartItemId!: ?OrderCheck.lineAlert(l.issues),
      };
    });
    final messages = {...check.messages(sent.lines), ...notices};
    if (timeGone) return _ask(messages.join('\n'), _timeKey);
    await appNav.alert(messages.join('\n'));
  }

  @override
  Widget build(BuildContext context) {
    final c = cart.value;
    // 처음 열기 전 · 로그인하며 옮기는 중 · 옮기지 못함 · 가격을 받지 못한 줄이 있으면(연결 실패) 불러오기 · 다시 시도를 보인다.
    final shown = _opened && !c.unpriced && !cart.syncing && !cart.unmoved
        ? c
        : null;
    final total = c.totalAmount;
    return ScreenFrame(
      screen: AppScreen.cart,
      // 빈 장바구니는 홈 표시줄까지 흰 바탕이다.
      background: shown != null && shown.isEmpty
          ? Colors.white
          : AppColors.page,
      busy: _busy,
      bottom: shown == null || shown.isEmpty
          ? null
          : Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.edge,
                12,
                AppSpace.edge,
                12 + MediaQuery.paddingOf(context).bottom,
              ),
              // 금액 버튼은 받은 높이를 다 채우므로 제 높이로 줄인다. 셈할 수 없는 줄이 있거나 1,000원 미만이면 끈다.
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (total != null && total > 0 && total < minPaymentAmount)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: KeepWordsText(
                        belowMinimumMessage,
                        textAlign: TextAlign.center,
                        style: AppText.itemSub.copyWith(color: AppColors.alert),
                      ),
                    ),
                  PayButton(
                    amount: total ?? 0,
                    onTap: total != null && total >= minPaymentAmount
                        ? _pay
                        : null,
                  ),
                ],
              ),
            ),
      child: Loading<Cart>(
        data: shown,
        error: cart.syncing
            ? null
            : shown == null && _opened && _error == null
            ? const ApiException(0, ApiClient.offlineMessage)
            : _error,
        onRetry: () {
          setState(() => _error = null);
          _load();
        },
        builder: (c) => c.isEmpty ? const _Empty() : _body(c),
      ),
    );
  }

  // 줄은 20줄까지라 한 번에 다 그린다 — 안내 뒤 화면 밖의 픽업시간 · 결제수단 영역으로도 옮길 수 있게.
  Widget _body(Cart c) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 점포가 바뀐 뒤 새 점포 정보를 받기 전에는 점포 줄을 빼 둔다.
        if (_info case (:final id, :final info) when id == c.storeId)
          _store(id, info),
        const SizedBox(height: 10),
        CartSection(
          title: '주문 상품정보',
          trailing: '테이크아웃',
          line: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.edge,
            0,
            AppSpace.edge,
            32,
          ),
          children: [
            for (final (i, line) in c.lines.indexed)
              _line(c, line, last: i == c.lines.length - 1),
            const SizedBox(height: 16),
            AddMenuButton(
              onTap: () => appNav.push<void>(
                AppScreen.storeMain,
                args: (storeId: c.storeId!, productId: null),
              ),
            ),
          ],
        ),
        _pickup(c.storeId!),
        _payment(),
        _notice(),
        const SizedBox(height: 24),
      ],
    ),
  );

  Widget _pickup(int storeId) {
    final choices = _choices(storeId);
    return CartSection(
      key: _timeKey,
      title: '예상 픽업시간',
      star: true,
      line: true,
      padding: const EdgeInsets.fromLTRB(AppSpace.edge, 22, AppSpace.edge, 32),
      children: [
        for (var i = 0; i < choices.length; i += 3) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            spacing: 8,
            children: [
              for (var j = i; j < i + 3; j++)
                Expanded(
                  child: j < choices.length
                      ? ChoiceBox(
                          pickupLabel(choices[j]),
                          selected: choices[j] == _minutes,
                          onTap: () => setState(() => _minutes = choices[j]),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        const CartLabel('요청사항'),
        const SizedBox(height: 9.5),
        SelectBox(_note ?? noNote, onTap: _chooseNote),
      ],
    );
  }

  Widget _payment() => CartSection(
    key: _payKey,
    title: '결제수단',
    line: true,
    padding: const EdgeInsets.fromLTRB(AppSpace.edge, 24, AppSpace.edge, 32),
    children: [
      for (final m in PayMethod.values) ...[
        if (m.index > 0) const SizedBox(height: 10),
        PayBox(
          m.label,
          icon: m.icon,
          iconOn: m.iconOn,
          selected: m == _method,
          onTap: () => setState(() => _method = m),
        ),
      ],
    ],
  );

  /// 취소 제한 안내(PL ORD-03).
  Widget _notice() => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(AppSpace.edge, 16, AppSpace.edge, 24),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 3,
          height: 3,
          margin: const EdgeInsets.fromLTRB(2, 9, 7, 0),
          decoration: const BoxDecoration(
            color: AppColors.sub,
            shape: BoxShape.circle,
          ),
        ),
        const Expanded(
          child: KeepWordsText(
            '점포가 접수하면 앱에서 취소할 수 없습니다.',
            style: AppText.itemSub,
          ),
        ),
      ],
    ),
  );

  /// 기준 위치(홈과 같은 위치)에서 점포까지 거리와 도보 시간(F-CRTEDT). 위치나 점포 좌표가 없으면 null.
  ({String distance, String? walk})? _distance(StoreInfo info) {
    final place = homeLocation.place;
    final lat = info.latitude;
    final lng = info.longitude;
    if (place == null || lat == null || lng == null) return null;
    return distanceParts(
      Geolocator.distanceBetween(place.lat, place.lng, lat, lng),
    );
  }

  Widget _store(int storeId, StoreInfo info) {
    final far = _distance(info);
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(AppSpace.edge, 24, AppSpace.edge, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 16,
            children: [
              Expanded(
                child: Tappable(
                  onTap: () => appNav.push<void>(
                    AppScreen.storeInfo,
                    args: (storeId: storeId, productId: null),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3.5,
                    children: [
                      KeepWordsText(info.name, style: AppText.nameLarge),
                      if (info.address case final address?)
                        KeepWordsText(address, style: AppText.itemSub),
                    ],
                  ),
                ),
              ),
              // 디자인 가이드처럼 점포 이름 오른쪽에 거리(크게)와 도보 시간.
              if (far != null)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          far.distance,
                          style: AppText.headline.copyWith(
                            fontWeight: FontWeight.w500,
                            color: AppColors.distance,
                          ),
                        ),
                        if (far.walk case final walk?)
                          Text(
                            walk,
                            style: AppText.itemSub.copyWith(
                              color: AppColors.distance,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (info.latitude != null && info.longitude != null)
            InfoButton(
              'map_fold',
              '지도보기',
              iconSize: 17,
              iconColor: null,
              onTap: () => openStoreMap(info),
            ),
        ],
      ),
    );
  }

  Widget _line(Cart c, CartLine line, {required bool last}) {
    final invalid = line.issues.contains(CartIssue.optionInvalid);
    return OrderTile(
      name: line.productName,
      price: line.priceAmount ?? 0,
      originalPrice: line.listPriceAmount,
      // 결제 전 확인이 붙인 표시가 먼저다(일시품절 · 주문 불가 · 옵션 다시 선택).
      alert:
          _checked[line.cartItemId] ??
          (invalid
              ? '필수옵션 미선택'
              : line.issues.isNotEmpty
              ? '주문 불가'
              : null),
      options: [
        for (final o in line.options)
          (
            [o.optionName, if (o.quantity > 1) '${o.quantity}'].join(' '),
            o.addedAmount == null ? '' : '+${won(o.addedAmount!)}',
          ),
      ],
      total: line.lineAmount,
      count: line.quantity,
      onMinus: line.quantity > 1
          ? () => _run(() => cart.changeQuantity(line, line.quantity - 1))
          : null,
      onPlus: line.quantity < maxLineQuantity
          ? () => _run(() => cart.changeQuantity(line, line.quantity + 1))
          : null,
      // 옵션이 있는 메뉴만 — 옵션을 지워 필수 묶음이 빈 줄은 다시 선택해야 하니 보인다.
      onChangeOption:
          line.options.isNotEmpty ||
              line.issues.isNotEmpty ||
              _hasOptions[(c.storeId!, line.productId)] == true
          ? () => _changeOptions(c, line)
          : null,
      onDelete: () => _run(() => cart.remove(line)),
      line: !last,
    );
  }
}

/// 빈 장바구니 — 글과 [점포 둘러보기](홈 탭, NAV-09).
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.edge,
              24,
              AppSpace.edge,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Center(
              child: EmptyView(
                icon: 'empty_cart',
                title: '장바구니에 담은 메뉴가 없습니다.',
                action: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: AppButton.look(
                    '점포 둘러보기',
                    ButtonLook.active,
                    onTap: () => appNav.goTab(AppScreen.home),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
