import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/badges.dart';
import '../../widgets/buttons.dart';
import '../../widgets/count_stepper.dart';
import '../../widgets/format.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/top_nav.dart';
import '../option_list.dart';
import '../sample_menu.dart';
import '../sample_options.dart';
import '../store_parts.dart';
import 'cart_screen.dart';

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
      onCart: openCart,
    ),
    sections: [_info(), _options()],
    nav: SampleBottomBar(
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
      padding: const EdgeInsets.fromLTRB(AppSpace.edge, 0, AppSpace.edge, 23),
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
            child: KeepWordsText(menu.name, style: AppText.nameLarge),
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
        child: OptionList(_pick, onChanged: () => setState(() {})),
      ),
    ],
  );
}
