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
import '../widgets/photo.dart';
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
          _SetView(pick, i, _change, last: i == m.optionSets.length - 1),
      ],
      const SizedBox(height: 24),
    ],
  );
}

/// 옵션 SET 하나 — 필수선택 표시, 라디오 · 체크박스, 수량, 「+가격」(MNU-03 ~ 05 · 10).
class _SetView extends StatelessWidget {
  const _SetView(this.pick, this.index, this.change, {required this.last});

  final OptionPick pick;
  final int index;
  final void Function(VoidCallback) change;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final set = pick.sets[index];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.side),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 4),
            child: Row(
              children: [
                Expanded(child: Text(set.name, style: AppText.strong)),
                if (set.isRequired)
                  Text(
                    '필수선택',
                    style: AppText.small.copyWith(color: AppColors.error),
                  ),
              ],
            ),
          ),
          for (final o in set.options) _OptionRow(pick, index, o, change),
          if (!last) const Divider(height: 16, color: AppColors.tabLine),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow(this.pick, this.set, this.option, this.change);

  final OptionPick pick;
  final int set;
  final MenuOption option;
  final void Function(VoidCallback) change;

  @override
  Widget build(BuildContext context) {
    final o = option;
    final multiple = pick.sets[set].isMultiple;
    final qty = pick.qtyOf(set, o);
    final picked = qty > 0;
    final onTap = o.isSoldOut ? null : () => change(() => pick.toggle(set, o));
    final mark = multiple
        ? Checkbox(
            value: picked,
            onChanged: onTap == null ? null : (_) => onTap(),
          )
        // 라디오는 줄 전체가 누르는 곳이라 모양만 그린다.
        : Icon(
            picked ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            color: o.isSoldOut
                ? AppColors.tabOff
                : picked
                ? AppColors.primary
                : AppColors.fieldLine,
          );
    final color = o.isSoldOut
        ? AppColors.tabOff
        : picked
        ? AppColors.primary
        : AppColors.ink;
    return Semantics(
      checked: picked,
      inMutuallyExclusiveGroup: !multiple,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        // 긴 이름 · 큰 글자에서는 줄이 늘어난다.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              // 선택 상태는 줄의 Semantics 가 알린다.
              SizedBox(width: 32, child: ExcludeSemantics(child: mark)),
              const SizedBox(width: 6),
              // 글자가 커서 한 줄에 들어가지 않으면 수량과 금액이 아랫줄로 간다.
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      o.isSoldOut ? '${o.name} · 일시품절' : o.name,
                      style: AppText.body.copyWith(color: color),
                    ),
                    Wrap(
                      spacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (o.maxQuantity != null)
                          // 꺼진 −/+ 를 눌러도 줄 전체 누르기(선택 · 해제)로 넘어가지 않게 막는다.
                          GestureDetector(
                            onTap: () {},
                            excludeFromSemantics: true,
                            behavior: HitTestBehavior.opaque,
                            child: CountStepper.small(
                              label: o.name,
                              count: qty,
                              onMinus: pick.canStep(set, o, -1)
                                  ? () => change(() => pick.step(set, o, -1))
                                  : null,
                              onPlus: pick.canStep(set, o, 1)
                                  ? () => change(() => pick.step(set, o, 1))
                                  : null,
                            ),
                          ),
                        // 0원도 「+0원」(MNU-05).
                        Text(
                          '+${won(o.extraPriceAmount)}',
                          style: AppText.body.copyWith(color: color),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    // ScreenFrame 은 아래 칸을 SafeArea 로 감싸지 않으니 홈 표시줄만큼 직접 비운다.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpace.side,
        8,
        AppSpace.side,
        8 + MediaQuery.paddingOf(context).bottom,
      ),
      child: AppButton(
        label,
        onTap: can ? () => appNav.toast('장바구니는 준비 중입니다.') : null,
      ),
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
