import 'dart:math' show max;

import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/badges.dart';
import '../../widgets/buttons.dart';
import '../../widgets/count_stepper.dart';
import '../../widgets/format.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/select_options.dart';
import '../../widgets/top_nav.dart';
import '../sample_menu.dart';
import '../sample_options.dart';
import '../store_parts.dart';

/// 메뉴상세(Figma 18:2390). 모양은 시안, 동작과 문구는 명세(F-MNUDTL · PL-MNUDTL)를 따른다.
/// 담으면 담은 수량을 돌려주고 닫힌다.
class MenuDetailSampleScreen extends StatefulWidget {
  const MenuDetailSampleScreen({
    super.key,
    this.menu = sampleMenu,
    this.open = true,
    this.cart = sampleCart,
  });

  final SampleMenuItem menu;

  /// 거짓이면 준비중 점포다. 볼 수는 있고 담을 수 없다(MNU-15).
  final bool open;

  /// 장바구니에 있는 수량.
  final int cart;

  @override
  State<MenuDetailSampleScreen> createState() => _MenuDetailSampleScreenState();
}

class _MenuDetailSampleScreenState extends State<MenuDetailSampleScreen> {
  final _pick = SamplePick(sampleOptionSets);

  void _count(int to) => setState(() => _pick.count = to);

  void _add() {
    // 닫히는 동안 다시 눌러도 한 번만 담는다.
    if (ModalRoute.isCurrentOf(context) ?? true) appNav.close(_pick.count);
  }

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: TopNav(
      title: widget.menu.name,
      onBack: appNav.back,
      cartCount: widget.cart,
      onCart: noop,
    ),
    sections: [_info(), _options()],
    nav: _AddBar(
      AppButton.look(
        !widget.open
            ? '준비중'
            : _pick.ready
            ? '${won(_pick.total(widget.menu.price))} 장바구니 담기'
            : '필수 옵션을 선택해 주세요',
        ButtonLook.active,
        onTap: widget.open && _pick.ready ? _add : null,
      ),
    ),
  );

  Widget _info() {
    final menu = widget.menu;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 23),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.tabLine)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 시안의 사진 칸. 크게 보기는 시안이 없어 누를 수 없다.
          SizedBox(
            height: 327,
            child: Center(
              child: Image.asset(
                'assets/design/${menu.photo}.png',
                width: 220,
                height: 327,
                fit: BoxFit.cover,
                semanticLabel: '${menu.name} 사진',
              ),
            ),
          ),
          if (menu.badges.isNotEmpty) Badges(menu.badges, tall: true),
          const SizedBox(height: 9),
          Semantics(
            header: true,
            child: KeepWordsText(
              menu.name,
              style: AppText.popupTitle.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
          if (menu.description.isNotEmpty)
            KeepWordsText(menu.description, style: AppText.itemSub),
          const SizedBox(height: 4),
          PriceLine(
            menu.price,
            menu.original,
            color: AppColors.ink,
            strike: AppColors.sub,
          ),
          const SizedBox(height: 18),
          CountStepper.filled(
            count: _pick.count,
            onMinus: _pick.count > 1 ? () => _count(_pick.count - 1) : null,
            onPlus: _pick.count < SamplePick.maxCount
                ? () => _count(_pick.count + 1)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _options() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.fromLTRB(22, 23, 22, 15),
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
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final (i, set) in _pick.sets.indexed) _set(i, set)],
        ),
      ),
    ],
  );

  Widget _set(int at, SampleOptionSet set) => Container(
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
                child: KeepWordsText(
                  set.name,
                  style: AppText.itemName.copyWith(
                    fontSize: 16,
                    letterSpacing: -0.4,
                    color: AppColors.dark,
                  ),
                ),
              ),
              if (set.required)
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
        for (final (i, option) in set.options.indexed)
          _option(at, i, set, option),
      ],
    ),
  );

  Widget _option(int set, int at, SampleOptionSet of, SampleOption option) {
    final count = _pick.countOf(set, at);
    final amount = '+${won(option.price)}';
    void toggle() => setState(() => _pick.toggle(set, at));
    if (!of.many) {
      return RadioOption(
        option.name,
        value: at,
        groupValue: count > 0 ? at : null,
        onChanged: (_) => toggle(),
        amount: amount,
      );
    }
    final max = option.max;
    if (max == null) {
      return CheckOption(
        option.name,
        value: count > 0,
        onChanged: (_) => toggle(),
        amount: amount,
      );
    }
    void step(int by) => setState(() => _pick.setCount(set, at, count + by));
    // 글자가 커서 한 줄에 들어가지 않으면 수량과 금액이 아랫줄로 간다.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        CheckOption(option.name, value: count > 0, onChanged: (_) => toggle()),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            CountStepper.small(
              count: count,
              label: option.name,
              onMinus: count > 0 ? () => step(-1) : null,
              onPlus: count < max ? () => step(1) : null,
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
}

/// 화면 아래에 붙는 버튼 자리. 명세에만 있어 고정된 막대의 선과 여백은 시안에 없다.
class _AddBar extends StatelessWidget {
  const _AddBar(this.button);

  final Widget button;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(
      22,
      11,
      22,
      max(12, MediaQuery.paddingOf(context).bottom),
    ),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: AppColors.tabLine)),
    ),
    child: button,
  );
}
