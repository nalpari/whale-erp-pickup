import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../cart/cart_models.dart';
import '../cart/cart_state.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/badges.dart';
import '../widgets/buttons.dart';
import '../widgets/count_stepper.dart';
import '../widgets/format.dart';
import '../widgets/photo.dart';
import 'option_pick.dart';
import 'option_view.dart';
import 'store_models.dart';
import 'store_widgets.dart';

/// 메뉴 상세(F-MNUDTL · PL-MNUDTL) — 메뉴 정보 · 수량 · 옵션 · [장바구니 담기] 금액.
class MenuDetailScreen extends StatefulWidget {
  const MenuDetailScreen(this.args, {super.key});

  final StoreArgs args;

  @override
  State<MenuDetailScreen> createState() => _MenuDetailScreenState();
}

class _MenuDetailScreenState extends State<MenuDetailScreen> {
  MenuDetail? _menu;
  OptionPick? _pick;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final m = await StoreApi.menu(
        widget.args.storeId,
        widget.args.productId!,
      );
      if (!mounted) return;
      setState(() {
        _menu = m;
        _pick = OptionPick(m.optionSets);
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _change(VoidCallback f) => setState(f);

  @override
  Widget build(BuildContext context) {
    final m = _menu;
    return ScreenFrame(
      screen: AppScreen.menuDetail,
      title: m?.name,
      background: Colors.white,
      action: const CartButton(),
      bottom: m == null ? null : _AddButton(widget.args, m, _pick!),
      child: Loading<MenuDetail>(
        data: m,
        error: _error,
        onRetry: () {
          setState(() => _error = null);
          _load();
        },
        builder: (m) => _body(m, _pick!),
      ),
    );
  }

  Widget _body(MenuDetail m, OptionPick pick) => ListView(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.side,
          16,
          AppSpace.side,
          20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => appNav.photo(m.imageUrl),
              child: Semantics(
                container: true,
                image: true,
                button: true,
                label: '${m.name} 사진 크게 보기',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpace.radius),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: AppPhoto(m.imageUrl),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (m.badges.isNotEmpty) ...[
              Badges(m.badges),
              const SizedBox(height: 6),
            ],
            Text(m.name, style: AppText.section),
            if (m.description != null) ...[
              const SizedBox(height: 2),
              Text(m.description!, style: AppText.small),
            ],
            const SizedBox(height: 6),
            PriceText(m.priceAmount, m.listPriceAmount),
            const SizedBox(height: 16),
            CountStepper.filled(
              count: pick.count,
              onMinus: pick.count > 1
                  ? () => _change(() => pick.count--)
                  : null,
              onPlus: pick.count < OptionPick.maxCount
                  ? () => _change(() => pick.count++)
                  : null,
            ),
          ],
        ),
      ),
      if (m.optionSets.isNotEmpty) ...[
        const SizedBox(height: 8, child: ColoredBox(color: AppColors.page)),
        const Padding(
          padding: EdgeInsets.fromLTRB(AppSpace.side, 20, AppSpace.side, 4),
          child: Text('옵션 설정', style: AppText.section),
        ),
        for (var i = 0; i < m.optionSets.length; i++)
          OptionSetView(pick, i, _change, last: i == m.optionSets.length - 1),
      ],
      const SizedBox(height: 24),
    ],
  );
}

/// 화면 아래 [장바구니 담기](MNU-07 · 10 · 15, S-MDCART). 담으면 점포 메인으로 돌아간다(NAV-09).
class _AddButton extends StatefulWidget {
  const _AddButton(this.args, this.menu, this.pick);

  final StoreArgs args;
  final MenuDetail menu;
  final OptionPick pick;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> {
  bool _busy = false;

  bool get _isCurrent =>
      mounted && (ModalRoute.of(context)?.isCurrent ?? false);

  Future<void> _add() async {
    setState(() => _busy = true);
    try {
      Future<AddOutcome> add({bool replace = false}) => cart.add(
        storeId: widget.args.storeId,
        productId: widget.args.productId!,
        productName: widget.menu.name,
        quantity: widget.pick.count,
        options: [
          for (final (o, qty) in widget.pick.picks)
            CartOption(
              productOptionId: o.id,
              optionName: o.name,
              quantity: qty,
            ),
        ],
        replaceOtherStore: replace,
      );
      var out = await add();
      if (out.otherStore) {
        // 기다리는 사이 위에 다른 화면(장바구니 등)이 열렸으면 묻거나 닫지 않는다.
        if (!_isCurrent) return;
        if (!await appNav.confirm(otherStoreMessage, ok: '담기')) return;
        out = await add(replace: true);
      }
      // 확인창이 닫히는 움직임 중에 부른 뒤로가기는 무시되므로 움직임이 끝난 뒤에 닫는다.
      await appNav.untilSettled();
      if (!_isCurrent) {
        if (out.notices.isNotEmpty) appNav.toast(out.notices.join('\n'));
        return;
      }
      await appNav.back();
      if (out.notices.isNotEmpty) appNav.toast(out.notices.join('\n'));
    } on ApiException catch (e) {
      // 기다리는 사이 화면을 나갔어도 담지 못한 것은 알린다.
      if (_isCurrent) {
        await appNav.alert(e.message);
      } else {
        appNav.toast(e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final menu = widget.menu;
    final pick = widget.pick;
    final label = !menu.isOpen
        ? '준비중'
        : menu.isSoldOut
        ? '일시품절'
        : '${won(pick.total(menu.priceAmount))} 장바구니 담기';
    final can = menu.isOpen && !menu.isSoldOut && pick.requiredPicked && !_busy;
    // ScreenFrame 은 아래 칸을 SafeArea 로 감싸지 않으니 홈 표시줄만큼 직접 비운다.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpace.side,
        8,
        AppSpace.side,
        8 + MediaQuery.paddingOf(context).bottom,
      ),
      child: AppButton(label, onTap: can ? _add : null),
    );
  }
}

/// 가격 — 프로모션이 더 쌀 때만 취소선 판매가를 함께(MNU-02).
class PriceText extends StatelessWidget {
  const PriceText(this.price, this.listPrice, {super.key});

  final int price;
  final int? listPrice;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: won(price), style: AppText.strong),
        if (listPrice != null) ...[
          const TextSpan(text: ' '),
          TextSpan(
            text: won(listPrice!),
            style: AppText.small.copyWith(
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ],
      ],
    ),
  );
}
