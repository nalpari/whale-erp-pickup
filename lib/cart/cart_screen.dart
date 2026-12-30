import 'package:flutter/material.dart';

import '../api/api_client.dart';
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
  Cart? _cart;
  StoreInfo? _info;
  int? _infoOf;
  ApiException? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final c = await cart.open();
      final info = await _infoFor(c);
      if (!mounted) return;
      setState(() {
        _cart = c;
        _info = info;
        _error = null;
      });
      await _tell(c.notices);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// 점포가 바뀔 때만 점포 정보를 다시 읽는다.
  Future<StoreInfo?> _infoFor(Cart c) async {
    final id = c.storeId;
    if (id == null) return null;
    if (id == _infoOf && _info != null) return _info;
    final info = await StoreApi.info(id);
    _infoOf = id;
    return info;
  }

  /// 정리한 것 · 합친 것을 한 번에 알린다(F-CRTEDT).
  Future<void> _tell(List<String> notices) async {
    if (notices.isEmpty || !mounted) return;
    await appNav.alert(notices.join('\n'));
  }

  /// 고친 장바구니를 받아 다시 그린다. 실패하면 알리고 다시 연다.
  Future<void> _run(Future<Cart> Function() change) async {
    setState(() => _busy = true);
    try {
      final c = await change();
      final info = await _infoFor(c);
      if (!mounted) return;
      setState(() {
        _cart = c;
        _info = info;
      });
      await _tell(c.notices);
    } on ApiException catch (e) {
      if (!mounted) return;
      await appNav.alert(e.message);
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changeOptions(int index, CartLine line) async {
    final options = await appNav.push<List<CartOption>>(
      AppScreen.optionChange,
      args: (storeId: _cart!.storeId!, line: line),
    );
    if (options == null || !mounted) return;
    await _run(() => cart.changeOptions(index, options));
  }

  @override
  Widget build(BuildContext context) {
    final c = _cart;
    final total = c?.totalAmount;
    return ScreenFrame(
      screen: AppScreen.cart,
      // 빈 장바구니는 홈 표시줄까지 흰 바탕이다.
      background: c != null && c.isEmpty ? Colors.white : AppColors.page,
      busy: _busy,
      bottom: c == null || c.isEmpty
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
        data: c,
        error: _error,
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
      if (_info case final info?) _store(c.storeId!, info),
      const SizedBox(height: 10),
      CartSection(
        title: '주문 상품정보',
        trailing: '테이크아웃',
        line: true,
        padding: const EdgeInsets.fromLTRB(AppSpace.edge, 0, AppSpace.edge, 32),
        children: [
          for (final (i, line) in c.lines.indexed)
            _line(i, line, last: i == c.lines.length - 1),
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

  Widget _store(int storeId, StoreInfo info) => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(AppSpace.edge, 24, AppSpace.edge, 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Tappable(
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

  Widget _line(int index, CartLine line, {required bool last}) {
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
          ? () => _run(() => cart.changeQuantity(index, line.quantity - 1))
          : null,
      onPlus: line.quantity < maxLineQuantity
          ? () => _run(() => cart.changeQuantity(index, line.quantity + 1))
          : null,
      // 옵션이 있는 메뉴만 — 옵션을 지워 필수 묶음이 빈 줄은 다시 선택해야 하니 보인다.
      onChangeOption: line.options.isEmpty && line.issues.isEmpty
          ? null
          : () => _changeOptions(index, line),
      onDelete: () => _run(() => cart.remove(index)),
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
