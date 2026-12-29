import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/format.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/motion.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/top_nav.dart';
import '../drink.dart';
import '../order_tabs.dart';
import '../sample_order.dart';
import '../store_filter.dart';
import '../store_parts.dart';
import 'order_detail_screen.dart';

/// 주문내역(Figma 25:2107). 모양과 문구는 시안, 동작은 명세(F-ORDLST · S-OLLIST)를 따른다.
/// 하단 메뉴는 `HomeSampleTabs` 가 보인다.
class OrdersSampleScreen extends StatefulWidget {
  const OrdersSampleScreen({super.key, this.orders});

  /// 없으면 [sampleOrders] 다.
  final List<SampleOrder>? orders;

  @override
  State<OrdersSampleScreen> createState() => _OrdersSampleScreenState();
}

class _OrdersSampleScreenState extends State<OrdersSampleScreen> {
  /// 최근 주문일시 순(S-OLLIST).
  late final _orders = [...widget.orders ?? sampleOrders]
    ..sort((a, b) => b.paidAt.compareTo(a.paidAt));
  OrderTab _tab = OrderTab.active;

  void _open(SampleOrder order) => appNav.push<void>(
    AppScreen.search,
    args: BackScope(
      screen: AppScreen.search,
      child: OrderDetailSampleScreen(order: order),
    ),
  );

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: const TopNav(title: '주문내역'),
    sections: [
      Container(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 23),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: AppColors.tabLine)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const KeepWordsText.rich(
              TextSpan(
                text: '최근 ',
                children: [
                  TextSpan(
                    text: '1년',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: '까지의 이력만 조회 가능합니다.'),
                ],
              ),
              style: AppText.item,
            ),
            const SizedBox(height: 12),
            OrderTabBar(
              tab: _tab,
              onChanged: (tab) => setState(() => _tab = tab),
            ),
          ],
        ),
      ),
      _list(),
    ],
  );

  /// 칸을 바꾸면 새 목록이 나타난다.
  Widget _list() {
    final orders = _orders.where((o) => OrderTab.of(o) == _tab).toList();
    return TweenAnimationBuilder<double>(
      key: ValueKey(_tab),
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.check,
      curve: AppMotion.curve,
      builder: (_, t, child) => Opacity(opacity: t, child: child),
      child: orders.isEmpty
          ? const StoreSection(
              border: false,
              bottom: 0,
              children: [
                EmptyStores(
                  '주문 내역이 없습니다.',
                  icon: 'empty_orders',
                  message: '매장에서 메뉴를 선택해 픽업 주문할 수 있습니다',
                ),
              ],
            )
          : SampleSections([
              for (final o in orders)
                HistoryTile(
                  photo: SampleDrink(o.photo, height: 73),
                  date: dateClock(o.paidAt),
                  summary: '${o.menu} ${o.count}개',
                  store: o.store,
                  step: o.step,
                  canceled: o.cancel != null,
                  onTap: () => _open(o),
                ),
            ], safeBottom: false),
    );
  }
}
