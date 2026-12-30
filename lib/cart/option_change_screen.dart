import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../store/option_pick.dart';
import '../store/option_view.dart';
import '../store/store_models.dart';
import '../store/store_widgets.dart' show Loading;
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/format.dart';
import 'cart_models.dart';

/// 옵션변경이 받는 값 — 장바구니 점포와 고칠 줄.
typedef OptionChangeArgs = ({int storeId, CartLine line});

/// 옵션변경 풀팝업(S-CEOPTC · NAV-15). 담긴 옵션이 선택된 채로 열리고, [변경하기]면 선택한 옵션을 돌려주고 닫는다.
/// 그냥 닫으면 바뀌지 않는다.
class OptionChangeScreen extends StatefulWidget {
  const OptionChangeScreen(this.args, {super.key});

  final OptionChangeArgs args;

  @override
  State<OptionChangeScreen> createState() => _OptionChangeScreenState();
}

class _OptionChangeScreenState extends State<OptionChangeScreen> {
  MenuDetail? _menu;
  OptionPick? _pick;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final line = widget.args.line;
    try {
      final m = await StoreApi.menu(widget.args.storeId, line.productId);
      if (!mounted) return;
      setState(() {
        _menu = m;
        _pick = OptionPick.picked(m.optionSets, {
          for (final o in line.options) o.productOptionId: o.quantity,
        });
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _change(VoidCallback f) => setState(f);

  @override
  Widget build(BuildContext context) {
    final m = _menu;
    final pick = _pick;
    return ScreenFrame(
      screen: AppScreen.optionChange,
      background: Colors.white,
      bottom: m == null || pick == null
          ? null
          : Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.side,
                8,
                AppSpace.side,
                8 + MediaQuery.paddingOf(context).bottom,
              ),
              // 금액은 메뉴 가격과 옵션 금액의 합이고 줄 수량은 곱하지 않는다.
              child: AppButton(
                '${won(m.priceAmount + pick.optionsAmount)} 변경하기',
                onTap: pick.requiredPicked
                    ? () => appNav.close([
                        for (final (o, qty) in pick.picks)
                          CartOption(
                            productOptionId: o.id,
                            optionName: o.name,
                            quantity: qty,
                          ),
                      ])
                    : null,
              ),
            ),
      child: Loading<MenuDetail>(
        data: m,
        error: _error,
        onRetry: () {
          setState(() => _error = null);
          _load();
        },
        builder: (m) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.side,
                20,
                AppSpace.side,
                4,
              ),
              child: Text(m.name, style: AppText.section),
            ),
            for (var i = 0; i < m.optionSets.length; i++)
              OptionSetView(
                pick!,
                i,
                _change,
                last: i == m.optionSets.length - 1,
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
