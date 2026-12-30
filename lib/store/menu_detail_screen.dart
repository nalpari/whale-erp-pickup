import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/badges.dart';
import '../widgets/buttons.dart';
import '../widgets/count_stepper.dart';
import '../widgets/format.dart';
import '../widgets/keep_words.dart';
import '../widgets/photo.dart';
import '../widgets/product_tiles.dart' show PriceLine;
import '../widgets/select_options.dart';
import '../widgets/store_list.dart' show BottomBar;
import 'option_pick.dart';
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
      bottom: m == null ? null : _AddButton(m, _pick!),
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
      Container(
        padding: const EdgeInsets.fromLTRB(AppSpace.edge, 0, AppSpace.edge, 23),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.tabLine)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 시안의 사진 칸(높이 327) 가운데에 정사각형으로 보인다. 누르면 화면 가득 본다(S-MDVIEW).
            SizedBox(
              height: 327,
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Semantics(
                    container: true,
                    image: true,
                    button: true,
                    label: '${m.name} 사진 크게 보기',
                    child: GestureDetector(
                      onTap: () => appNav.photo(m.imageUrl),
                      child: AppPhoto(m.imageUrl),
                    ),
                  ),
                ),
              ),
            ),
            if (m.badges.isNotEmpty) Badges(m.badges, tall: true),
            const SizedBox(height: 9),
            Semantics(
              header: true,
              child: KeepWordsText(m.name, style: AppText.nameLarge),
            ),
            if (m.description case final d?)
              KeepWordsText(d, style: AppText.itemSub),
            const SizedBox(height: 4),
            PriceLine(
              m.priceAmount,
              m.listPriceAmount,
              color: AppColors.ink,
              strike: AppColors.sub,
            ),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerLeft,
              child: CountStepper.filled(
                count: pick.count,
                onMinus: pick.count > 1
                    ? () => _change(() => pick.count--)
                    : null,
                onPlus: pick.count < OptionPick.maxCount
                    ? () => _change(() => pick.count++)
                    : null,
              ),
            ),
          ],
        ),
      ),
      if (m.optionSets.isNotEmpty) ...[
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.edge,
            21,
            AppSpace.edge,
            15,
          ),
          decoration: const BoxDecoration(
            border: Border.symmetric(
              horizontal: BorderSide(color: AppColors.soft),
            ),
          ),
          child: Semantics(
            header: true,
            child: const KeepWordsText('옵션 설정', style: AppText.headline),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.edge,
            12,
            AppSpace.edge,
            20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < m.optionSets.length; i++)
                _SetView(pick, i, _change),
            ],
          ),
        ),
      ],
    ],
  );
}

/// 옵션 SET 하나 — 필수선택 표시, 라디오 · 체크박스, 수량, 「+가격」(MNU-03 ~ 05 · 10).
class _SetView extends StatelessWidget {
  const _SetView(this.pick, this.index, this.change);

  final OptionPick pick;
  final int index;
  final void Function(VoidCallback) change;

  @override
  Widget build(BuildContext context) {
    final set = pick.sets[index];
    return Container(
      padding: const EdgeInsets.only(top: 14, bottom: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.soft)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            header: true,
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: KeepWordsText(set.name, style: AppText.subTitle),
                ),
                if (set.isRequired)
                  Text(
                    '필수선택',
                    style: AppText.item.copyWith(
                      fontWeight: FontWeight.w500,
                      color: AppColors.alert,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          for (final o in set.options) _option(o),
        ],
      ),
    );
  }

  Widget _option(MenuOption o) {
    final multiple = pick.sets[index].isMultiple;
    final qty = pick.qtyOf(index, o);
    // 0원도 「+0원」(MNU-05).
    final amount = '+${won(o.extraPriceAmount)}';
    final label = o.isSoldOut ? '${o.name} · 일시품절' : o.name;
    final onTap = o.isSoldOut
        ? null
        : () => change(() => pick.toggle(index, o));
    Widget mark({String? amount}) => multiple
        ? CheckOption(
            label,
            value: qty > 0,
            onChanged: onTap == null ? null : (_) => onTap(),
            amount: amount,
          )
        : RadioOption<int>(
            label,
            value: o.id,
            groupValue: qty > 0 ? o.id : null,
            onChanged: onTap == null ? null : (_) => onTap(),
            amount: amount,
          );
    final Widget row;
    if (o.maxQuantity == null) {
      row = mark(amount: amount);
    } else {
      // 글자가 커서 한 줄에 들어가지 않으면 수량과 금액이 아랫줄로 간다.
      row = Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          mark(),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              CountStepper.small(
                count: qty,
                label: o.name,
                onMinus: pick.canStep(index, o, -1)
                    ? () => change(() => pick.step(index, o, -1))
                    : null,
                onPlus: pick.canStep(index, o, 1)
                    ? () => change(() => pick.step(index, o, 1))
                    : null,
              ),
              Text(
                amount,
                style: AppText.itemSub.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.dark,
                ),
              ),
            ],
          ),
        ],
      );
    }
    // 일시품절은 흐리게 보이고 고를 수 없다(MNU-10).
    return o.isSoldOut ? Opacity(opacity: 0.4, child: row) : row;
  }
}

/// 화면 아래 [장바구니 담기](MNU-07 · 10 · 15, S-MDCART). 장바구니는 주문 쪽 일감에서 만든다.
class _AddButton extends StatelessWidget {
  const _AddButton(this.menu, this.pick);

  final MenuDetail menu;
  final OptionPick pick;

  @override
  Widget build(BuildContext context) {
    final label = !menu.isOpen
        ? '준비중'
        : menu.isSoldOut
        ? '일시품절'
        : '${won(pick.total(menu.priceAmount))} 장바구니 담기';
    final can = menu.isOpen && !menu.isSoldOut && pick.requiredPicked;
    return BottomBar(
      AppButton.look(
        label,
        ButtonLook.active,
        onTap: can ? () => appNav.toast('장바구니는 준비 중입니다.') : null,
      ),
    );
  }
}
