import 'dart:async';

import 'package:flutter/material.dart';

import 'package:geolocator/geolocator.dart';

import '../api/api_client.dart';
import '../home/home_location.dart';
import '../home/home_models.dart' show distanceParts;
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../store/store_info_screen.dart' show openStoreMap;
import '../store/store_models.dart';
import '../store/store_widgets.dart' show Loading;
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/cart_section.dart';
import '../widgets/empty_view.dart';
import '../widgets/format.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/pay_box.dart';
import '../widgets/product_tiles.dart';
import '../widgets/store_list.dart' show InfoButton;
import 'cart_models.dart';
import 'cart_state.dart';

/// 장바구니(F-CRTEDT) — 점포 · 담은 메뉴(수량 · 옵션변경 · 삭제) · [메뉴추가]. 예상 픽업시간과 결제는 다음 단계에서 붙인다.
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

  @override
  void initState() {
    super.initState();
    cart.addListener(_onCart);
    homeLocation.addListener(_onPlace);
    _load();
  }

  @override
  void dispose() {
    cart.removeListener(_onCart);
    homeLocation.removeListener(_onPlace);
    super.dispose();
  }

  /// 기준 위치가 바뀌면 거리 · 도보 시간을 다시 그린다.
  void _onPlace() {
    if (mounted) setState(() {});
  }

  void _onCart() {
    if (!mounted) return;
    setState(() {});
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
      if (mounted) setState(() => _info = (id: id, info: info));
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
    setState(() => _busy = true);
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

  @override
  Widget build(BuildContext context) {
    final c = cart.value;
    // 처음 열기 전이거나, 가격을 받지 못한 줄이 있으면(연결 실패) 불러오기 · 다시 시도를 보인다.
    final shown = _opened && !c.unpriced ? c : null;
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
              // 금액 버튼은 받은 높이를 다 채우므로 제 높이로 줄인다. 결제는 다음 단계에서 붙인다.
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PayButton(
                    amount: total ?? 0,
                    onTap: total != null && total > 0
                        ? () => appNav.toast('결제는 준비 중입니다.')
                        : null,
                  ),
                ],
              ),
            ),
      child: Loading<Cart>(
        data: shown,
        error: shown == null && _opened && _error == null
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

  Widget _body(Cart c) => ListView(
    children: [
      // 점포가 바뀐 뒤 새 점포 정보를 받기 전에는 점포 줄을 빼 둔다.
      if (_info case (:final id, :final info) when id == c.storeId)
        _store(id, info),
      const SizedBox(height: 10),
      CartSection(
        title: '주문 상품정보',
        trailing: '테이크아웃',
        line: true,
        padding: const EdgeInsets.fromLTRB(AppSpace.edge, 0, AppSpace.edge, 32),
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
      const SizedBox(height: 24),
    ],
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
      alert: invalid
          ? '필수옵션 미선택'
          : line.issues.isNotEmpty
          ? '주문 불가'
          : null,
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
