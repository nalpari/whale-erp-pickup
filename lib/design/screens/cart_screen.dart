import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/choice_box.dart';
import '../../widgets/dock_scroll.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/motion.dart';
import '../../widgets/pay_box.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/select_box.dart';
import '../../widgets/top_nav.dart';
import '../cart_extras.dart';
import '../cart_parts.dart';
import '../map_sheet.dart';
import '../note_sheet.dart';
import '../on_entered.dart';
import '../option_sheet.dart';
import '../sample_cart.dart';
import '../sample_info.dart';
import '../sample_menu.dart';
import '../sample_order.dart';
import '../store_parts.dart';
import 'home_tabs.dart';
import 'order_done_screen.dart';
import 'store_info_screen.dart';
import 'store_screen.dart';

/// 머리줄 장바구니 아이콘이 연다. ← 는 연 화면으로 돌아간다(NAV-15).
void openCart() => appNav.push<void>(
  AppScreen.search,
  args: const BackScope(screen: AppScreen.search, child: CartSampleScreen()),
);

/// 가이드 목록에서 바로 여는 시트.
enum CartSheet { map, option, note, write }

/// 장바구니(Figma 19:3612). 모양은 시안, 동작과 문구는 명세(F-CRTEDT · F-PCKREQ · F-PAYMNT)를 따른다.
/// 명세 1차 범위에 없는 영역은 `cart_extras.dart` 에 있다.
class CartSampleScreen extends StatefulWidget {
  const CartSampleScreen({
    super.key,
    this.lines = sampleCartLines,
    this.sheet,
    this.minutes,
    this.toPay = false,
  });

  final List<SampleCartLine> lines;
  final CartSheet? sheet;

  /// 이미 선택한 예상 픽업시간. 결제 실패에서 돌아오면 유지된다(S-PRTIME).
  final int? minutes;

  /// 열리면 결제 수단으로 옮긴다. 결제 실패의 [다른 수단으로 결제]가 쓴다.
  final bool toPay;

  @override
  State<CartSampleScreen> createState() => _CartSampleScreenState();
}

/// 화면에 있는 한 줄. [gone] 이면 삭제해서 접히는 중이다.
class _Row {
  _Row(this.line) : count = line.count;

  SampleCartLine line;
  int count;
  bool gone = false;

  int get total => lineTotal(line, count);
}

class _CartSampleScreenState extends State<CartSampleScreen> with OnEntered {
  late final _rows = [for (final line in widget.lines) _Row(line)];
  final _timeKey = GlobalKey();
  final _payKey = GlobalKey();
  final _buttonKey = GlobalKey();

  late int? _minutes = widget.minutes;
  PayMethod? _method;

  /// 요청사항. 화면이 있는 동안만 가지고 있고 최근 목록에는 결제가 승인되면 넣는다(S-PRNOTE).
  String? _note;
  final _notes = [...sampleNotes];

  @override
  VoidCallback? get onEntered => switch (widget.sheet) {
    CartSheet.map => _openMap,
    CartSheet.option => () => _changeOption(_rows.first),
    CartSheet.note => _chooseNote,
    CartSheet.write => () => _chooseNote(write: true),
    null => widget.toPay ? () => _moveTo(_payKey) : null,
  };

  /// 결제 금액. 할인이 없어 줄 금액의 합이다(ORD-20).
  int get _total =>
      _rows.where((r) => !r.gone).fold(0, (sum, r) => sum + r.total);

  void _openStore() => appNav.push<void>(
    AppScreen.storeMain,
    args: const BackScope(
      screen: AppScreen.storeMain,
      child: StoreSampleScreen(store: sampleCartStore),
    ),
  );

  void _openInfo() => appNav.push<void>(
    AppScreen.storeInfo,
    args: BackScope(
      screen: AppScreen.storeInfo,
      child: StoreInfoSampleScreen(
        info: SampleStoreInfo(
          name: sampleCartStore.name,
          address: sampleCartAddress,
          intro: sampleIntro,
          notice: sampleNotice,
        ),
      ),
    ),
  );

  void _openMap() => showStoreMap(sampleCartStore.name);

  Future<void> _changeOption(_Row row) async {
    final options = await changeOptions(row.line);
    if (options == null || !mounted) return;
    final line = withOptions(row.line, options);
    final same = _rows
        .where((r) => r != row && !r.gone && sameLine(r.line, line))
        .firstOrNull;
    final count = row.count + (same?.count ?? 0);
    setState(() {
      row.line = line;
      row.count = count.clamp(1, maxLineCount);
      same?.gone = true;
    });
    if (count > maxLineCount) {
      await appNav.popup(
        title: '한 메뉴는 최대 $maxLineCount개까지 담을 수 있습니다.',
        cancel: null,
      );
    }
  }

  Future<void> _chooseNote({bool write = false}) async {
    final note = await chooseNote(_notes, selected: _note, write: write);
    if (note != null && mounted) setState(() => _note = note);
  }

  /// 빠진 것을 알리고 그 영역으로 옮긴다(S-PRTIME · S-PYAPPR).
  Future<void> _ask(String message, GlobalKey section) async {
    await appNav.popup(title: message, cancel: null);
    await _moveTo(section);
  }

  Future<void> _moveTo(GlobalKey section) async {
    final at = section.currentContext;
    if (at == null || !at.mounted) return;
    await Scrollable.ensureVisible(
      at,
      duration: AppMotion.move(at, AppMotion.travel),
      curve: AppMotion.travelCurve,
    );
  }

  Future<void> _pay() async {
    if (_minutes == null) return _ask('예상 픽업시간이 선택되지 않았습니다.', _timeKey);
    if (_method == null) return _ask('결제수단이 선택되지 않았습니다.', _payKey);
    final agreed = await appNav.popup(
      title: '점포가 접수하면 앱에서 취소할 수 없습니다',
      ok: '동의하고 결제',
    );
    if (!agreed || !mounted) return;
    // 결제창과 결제 확인 중 화면은 가이드에 없다. 이동 기록을 비워 돌아오지 않게 한다(NAV-08).
    appNav.reset(
      AppScreen.search,
      args: OrderDoneSampleScreen(
        order: SampleOrder(
          number: sampleOrderNumber,
          store: sampleCartStore.name,
          photo: 'fruit_tea',
          lines: [
            for (final r in _rows)
              if (!r.gone) withCount(r.line, r.count),
          ],
          times: [DateTime.now()],
          minutes: _minutes!,
          note: _note ?? '',
          method: _method!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final header = TopNav(title: '장바구니', onBack: appNav.back);
    if (_rows.every((r) => r.gone)) {
      return SampleFrame(header: header, body: _empty());
    }
    return SampleFrame(
      header: header,
      body: DockScroll(
        slot: _buttonKey,
        button: _payButton(),
        // 한 영역을 빼려면 그 줄만 지운다.
        child: SampleSections([
          _store(),
          _orders(),
          _pickup(),
          const PointSection(),
          _payment(),
          const BenefitSection(),
          _bottom(),
        ]),
      ),
    );
  }

  Widget _payButton() =>
      PayButton(amount: _total, onTap: _total > 0 ? _pay : null);

  /// 원 · 글 · 버튼을 한 묶음으로 보고 머리줄 아래부터 홈 표시줄 위까지의 가운데에 놓는다.
  Widget _empty() => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: AppMotion.check,
    builder: (_, t, child) => Opacity(opacity: t, child: child),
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
                    onTap: openHome,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _store() => Container(
    padding: const EdgeInsets.fromLTRB(AppSpace.edge, 32, AppSpace.edge, 22),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.tabLine)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 55),
          child: Row(
            spacing: 16,
            children: [
              Expanded(
                child: Tappable(
                  onTap: _openInfo,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3.5,
                    children: [
                      KeepWordsText(
                        sampleCartStore.name,
                        style: AppText.nameLarge,
                      ),
                      const KeepWordsText(
                        sampleCartAddress,
                        style: AppText.itemSub,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${sampleCartStore.meters.round()}m',
                        style: AppText.headline.copyWith(
                          fontWeight: FontWeight.w500,
                          color: AppColors.distance,
                        ),
                      ),
                      Text(
                        sampleCartWalk,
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
        ),
        InfoButton(
          'map_fold',
          '지도보기',
          iconSize: 17,
          iconColor: null,
          onTap: _openMap,
        ),
      ],
    ),
  );

  Widget _orders() {
    final last = _rows.lastWhere((r) => !r.gone);
    return CartSection(
      title: '주문 상품정보',
      trailing: '테이크아웃',
      line: true,
      padding: const EdgeInsets.fromLTRB(AppSpace.edge, 0, AppSpace.edge, 43),
      children: [
        for (final row in _rows)
          Reveal(
            key: ObjectKey(row),
            visible: !row.gone,
            onHidden: () => setState(() => _rows.remove(row)),
            child: _order(row, line: row != last),
          ),
        const SizedBox(height: 16),
        AddMenuButton(onTap: _openStore),
      ],
    );
  }

  Widget _order(_Row row, {required bool line}) {
    final item = row.line;
    void step(int by) => setState(() => row.count += by);
    return OrderTile(
      name: item.name,
      price: item.price,
      originalPrice: item.original,
      options: [
        for (final o in item.options) (optionLabel(o), optionAmount(o.price)),
      ],
      total: row.total,
      count: row.count,
      onMinus: row.count > 1 ? () => step(-1) : null,
      onPlus: row.count < maxLineCount ? () => step(1) : null,
      onChangeOption: item.options.isEmpty ? null : () => _changeOption(row),
      onDelete: () => setState(() => row.gone = true),
      line: line,
    );
  }

  Widget _pickup() => CartSection(
    key: _timeKey,
    title: '예상 픽업시간',
    star: true,
    line: true,
    padding: const EdgeInsets.fromLTRB(AppSpace.edge, 22, AppSpace.edge, 32),
    children: [
      for (final row in [pickupMinutes.take(3), pickupMinutes.skip(3)]) ...[
        if (row.first != pickupMinutes.first) const SizedBox(height: 4),
        Row(
          spacing: 8,
          children: [
            for (final m in row)
              Expanded(
                child: ChoiceBox(
                  pickupLabel(m),
                  selected: m == _minutes,
                  onTap: () => setState(() => _minutes = m),
                ),
              ),
          ],
        ),
      ],
      const SizedBox(height: 10.5),
      KeepWordsText(
        '※30분이 넘는 경우, 요청사항에 입력해주세요.',
        style: AppText.itemSub.copyWith(color: AppColors.strike),
      ),
      const SizedBox(height: 12),
      const CartLabel('요청 사항'),
      const SizedBox(height: 9.5),
      SelectBox(_note ?? '요청사항 선택', onTap: _chooseNote),
    ],
  );

  Widget _payment() => CartSection(
    key: _payKey,
    title: '결제 수단',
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
        if (m == PayMethod.card)
          Reveal(visible: _method == m, child: const CardFields()),
      ],
    ],
  );

  /// 안내, [결제하기]의 제자리, 아래 정보.
  Widget _bottom() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CartSection(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.edge,
          16,
          AppSpace.edge,
          24,
        ),
        children: [
          const KeepPayment(),
          const SizedBox(height: 8),
          _notice('점포가 접수하면 앱에서 취소할 수 없습니다.'),
          _notice('완성된 메뉴는 1시간 동안 보관한 뒤 폐기해요.'),
          // 시안의 안내 상자는 글보다 12 높고 그 아래가 18 이다.
          const SizedBox(height: 30),
          DockSlot(key: _buttonKey, button: _payButton()),
        ],
      ),
      const ColoredBox(color: AppColors.page, child: SizedBox(height: 1)),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpace.edge),
        child: AppFooter(
          links: [
            ('회사정보', noop),
            ('이용약관', noop),
            ('이용안내', noop),
            ('개인정보처리방침', noop),
          ],
        ),
      ),
    ],
  );

  static Widget _notice(String text) => Row(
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
      Expanded(child: KeepWordsText(text, style: AppText.itemSub)),
    ],
  );
}
