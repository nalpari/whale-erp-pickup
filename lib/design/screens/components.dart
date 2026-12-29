import 'package:flutter/material.dart';

import '../../home/list_parts.dart' show highlight;
import '../../navigation/app_nav.dart';
import '../../navigation/screen_frame.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/badges.dart';
import '../../widgets/bottom_nav.dart';
import '../../widgets/buttons.dart';
import '../../widgets/count_stepper.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/input_box.dart';
import '../../widgets/input_text.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/layer_popup.dart';
import '../../widgets/layer_sheet.dart';
import '../../widgets/motion.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/segment_tab.dart';
import '../../widgets/select_options.dart';
import '../../widgets/small_button.dart';
import '../../widgets/top_nav.dart';
import '../drink.dart';
import '../sample_order.dart';

void _none() {}

typedef _Part = (String, Widget);

/// 기본 컴포넌트를 한 화면에 모아 본다. 위의 묶음 이름을 누르면 그 위치로 스크롤한다.
class ComponentsPage extends StatefulWidget {
  const ComponentsPage({super.key});

  @override
  State<ComponentsPage> createState() => _ComponentsPageState();
}

class _ComponentsPageState extends State<ComponentsPage> {
  static const _looks = {
    ButtonLook.dark: 'Default',
    ButtonLook.active: 'Active',
    ButtonLook.pay: '결제',
    ButtonLook.gray: 'Gray',
    ButtonLook.line: 'Line',
    ButtonLook.darkSmall: '8r',
    ButtonLook.lineSmall: '8r_Line',
  };
  static const _menuBadges = <MenuBadge>[
    (name: '신메뉴', color: '#4C4DDC'),
    (name: 'HOT', color: '#DC2F43'),
    (name: 'ICE', color: '#4FBFFF'),
  ];
  static const _latte = SampleDrink('coffee_latte');
  static const _iced = SampleDrink('coffee_iced');

  final _keys = {
    for (final name in [
      '입력',
      '버튼',
      '선택',
      '탭과 이동',
      '뱃지',
      '카드',
      '팝업',
      '바텀시트',
      '결과 없음',
    ])
      name: GlobalKey(),
  };
  static const _codeError = '인증번호가 맞지 않아요. 다시 확인해 주세요.';
  final _code = TextEditingController(text: '1234');
  final _fixed = TextEditingController(text: 'whale@example.com');
  final _secret = TextEditingController(text: 'whale');
  final _checks = [false, true];
  final _toggles = [false, true];
  int _radio = 1;
  int _tab = 0;
  int _menu = 1;
  int _cart = 4;
  int _count = 1;
  int _orderCount = 1;

  @override
  void dispose() {
    _code.dispose();
    _fixed.dispose();
    _secret.dispose();
    super.dispose();
  }

  void _jump(GlobalKey key) => Scrollable.ensureVisible(
    key.currentContext!,
    duration: AppMotion.move(context, AppMotion.tab),
    curve: AppMotion.curve,
  );

  @override
  Widget build(BuildContext context) => ScreenFrame(
    screen: AppScreen.search,
    title: '컴포넌트',
    background: Colors.white,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.tabLine)),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final MapEntry(key: name, value: key) in _keys.entries)
                  Tappable(
                    onTap: () => _jump(key),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      child: Text(name, style: AppText.itemName),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          // 묶음 위치로 바로 옮길 수 있게 모두 미리 그린다(ListView 는 보이는 것만 그린다).
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _section('입력', _inputs()),
                _section('버튼', _buttons()),
                _section('선택', _selects()),
                _section('탭과 이동', _navs()),
                _section('뱃지', _badges()),
                _section('카드', _cards()),
                _section('팝업', _popups()),
                _section('바텀시트', _sheets()),
                _section('결과 없음', _empties()),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _section(String title, List<_Part> parts) => Column(
    key: _keys[title],
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
        child: Semantics(
          header: true,
          child: KeepWordsText(title, style: AppText.title),
        ),
      ),
      for (final (name, part) in parts) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          child: KeepWordsText(name, style: AppText.small),
        ),
        // 머리줄과 하단 메뉴는 폰 너비를 다 쓴다.
        part is TopNav || part is BottomNav
            ? part
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: part,
              ),
      ],
    ],
  );

  List<_Part> _badges() => [
    ('상품 뱃지 — 신메뉴 · HOT · ICE', const Badges(_menuBadges, tall: true)),
    ('주문 상태 뱃지 — 주문접수 · 제조중 · 제조완료', const Badges(orderBadges, tall: true)),
    (
      '준비중 — 점포명 옆',
      const Align(alignment: Alignment.centerLeft, child: ClosedBadge()),
    ),
    (
      '개수 — 묶음 제목 옆',
      const Wrap(
        spacing: 8,
        children: [SectionCount(4), SectionCount(12), SectionCount(120)],
      ),
    ),
    (
      '장바구니 숫자 — 기본과 사진 위, 99 를 넘으면 99+',
      const Wrap(
        spacing: 8,
        children: [
          CartButton(count: 4, onTap: _none),
          CartButton.round(count: 12, onTap: _none),
          CartButton(count: 100, onTap: _none),
        ],
      ),
    ),
  ];

  List<_Part> _inputs() => [
    ('기본', const InputBox(label: '이름', hint: '이름을 입력해 주세요')),
    (
      '비밀번호 — 눈 아이콘으로 보기 · 숨기기',
      const InputBox(label: '비밀번호', hint: '비밀번호를 입력해 주세요', password: true),
    ),
    ('읽기 전용', InputBox(label: '이메일', controller: _fixed, readOnly: true)),
    ('바꿀 수 없는 값', InputBox(label: '이메일', controller: _fixed, fixed: true)),
    (
      '지우기와 눈 아이콘',
      InputBox(
        label: '비밀번호',
        controller: _secret,
        password: true,
        clearable: true,
      ),
    ),
    (
      '읽기 전용 비밀번호(시안 모양)',
      const InputBox(
        label: '비밀번호',
        hint: '비밀번호를 입력해 주세요',
        password: true,
        readOnly: true,
      ),
    ),
    ('꺼짐', const InputBox(label: '이름', hint: '이름을 입력해 주세요', enabled: false)),
    (
      '오류 · 남은 시간',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InputBox(
            label: '인증번호',
            showLabel: true,
            required: true,
            error: _codeError,
            timeLeft: const Duration(minutes: 2, seconds: 41),
            controller: _code,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          const InputNote(_codeError, error: true),
        ],
      ),
    ),
  ];

  List<_Part> _buttons() => [
    for (final look in ButtonLook.values)
      (_looks[look]!, AppButton.look('LOGIN', look, onTap: _none)),
    (
      '아이콘이 있는 버튼',
      AppButton.look(
        '전자 영수증 다운로드',
        ButtonLook.dark,
        asset: 'download',
        onTap: _none,
      ),
    ),
  ];

  List<_Part> _selects() => [
    (
      '체크박스',
      _column([
        for (final i in [0, 1])
          CheckOption(
            '프랜차이즈',
            value: _checks[i],
            onChanged: (v) => setState(() => _checks[i] = v),
          ),
      ]),
    ),
    (
      '토글',
      _column([
        for (final i in [0, 1])
          ToggleOption(
            '프랜차이즈',
            value: _toggles[i],
            onChanged: (v) => setState(() => _toggles[i] = v),
          ),
      ]),
    ),
    (
      '라디오',
      _column([
        for (final i in [0, 1])
          RadioOption(
            '프랜차이즈',
            value: i,
            groupValue: _radio,
            onChanged: (v) => setState(() => _radio = v),
          ),
      ]),
    ),
  ];

  List<_Part> _navs() => [
    (
      '탭',
      SegmentTab(
        labels: const ['아이디 찿기', '비밀번호 찿기'],
        index: _tab,
        onChanged: (i) => setState(() => _tab = i),
      ),
    ),
    (
      '머리줄 — 장바구니를 누르면 숫자가 늘어난다',
      TopNav(
        title: '회원가입',
        onBack: appNav.back,
        cartCount: _cart,
        onCart: () => setState(() => _cart++),
      ),
    ),
    (
      '머리줄 — 오른쪽 작은 버튼',
      TopNav(
        title: '내정보 수정',
        onBack: appNav.back,
        action: const SmallButton(
          '회원탈퇴',
          onTap: _none,
          color: AppColors.primary,
          border: AppColors.primary,
          padding: EdgeInsets.fromLTRB(8, 5, 8, 4),
        ),
      ),
    ),
    ('머리줄 — 풀팝업은 오른쪽 끝에 X', const TopNav(title: '주소검색', onClose: _none)),
    (
      '머리줄 — 가운데 제목과 X',
      const TopNav(title: '전자 영수증', center: true, onClose: _none),
    ),
    (
      '하단 메뉴',
      BottomNav(
        items: const [
          (icon: 'nav_home', label: '홈'),
          (icon: 'nav_favorite', label: '찜'),
          (icon: 'nav_orders', label: '주문내역'),
          (icon: 'nav_my', label: '마이페이지'),
        ],
        index: _menu,
        onChanged: (i) => setState(() => _menu = i),
      ),
    ),
    (
      '수량',
      CountStepper.filled(
        count: _count,
        onMinus: _count > 1 ? () => setState(() => _count--) : null,
        onPlus: () => setState(() => _count++),
      ),
    ),
    (
      'Footer',
      const AppFooter(
        links: [
          ('회사정보', _none),
          ('이용약관', _none),
          ('이용안내', _none),
          ('개인정보처리방침', _none),
        ],
      ),
    ),
  ];

  List<_Part> _cards() => [
    (
      'Product_reorder',
      ReorderTile(
        photo: _iced,
        name: '힘이나는커피생활 무교점',
        summary: reorderSummary(sampleReorders.first.lines),
        onReorder: _none,
        onTap: _none,
      ),
    ),
    (
      'Store',
      const StoreTile(
        photo: _iced,
        name: '힘이나는커피생활 무교점',
        menus: '아메리카노, 요거트, 쿠키',
        favorites: 28,
        orders: 34,
        distance: '58m 도보 1분',
        onTap: _none,
      ),
    ),
    (
      'Store — 준비중과 [찜 삭제]',
      const StoreTile(
        photo: _iced,
        name: '힘이나는커피생활 무교점',
        menus: '말차코튼딸기라떼, 아메리카노',
        favorites: 28,
        orders: 34,
        distance: '58m 도보 1분',
        closed: true,
        onTap: _none,
        onUnfavorite: _none,
      ),
    ),
    (
      'Store_search',
      Align(
        alignment: Alignment.centerLeft,
        child: SearchTile(
          photo: _latte,
          name: highlight('아메리카노 신촌점', '아메리카노', AppText.itemName),
          address: '서대문구 신촌동',
          onTap: _none,
        ),
      ),
    ),
    (
      'Store_price',
      const PriceTile(
        photo: _iced,
        name: '말차코튼샷라떼',
        description: '상큼한 복숭아의 달콤함과 부드러운 복숭아요거트',
        price: 6000,
        originalPrice: 8600,
        onTap: _none,
      ),
    ),
    (
      'Store_price — 상품 뱃지',
      const PriceTile(
        photo: _iced,
        name: '말차코튼샷라떼',
        description: '상큼한 복숭아의 달콤함과 부드러운 복숭아요거트',
        price: 6000,
        originalPrice: 8600,
        badges: _menuBadges,
        onTap: _none,
      ),
    ),
    (
      'Store_price — 일시품절',
      const PriceTile(
        photo: _iced,
        name: '말차코튼샷라떼',
        description: '상큼한 복숭아의 달콤함과 부드러운 복숭아요거트',
        price: 6000,
        originalPrice: 8600,
        soldOut: true,
      ),
    ),
    (
      'Order Product — 금액은 시안 값 그대로다',
      OrderTile(
        name: '복숭아 아이스티',
        price: 6000,
        originalPrice: 8600,
        options: const [('아이스', '0원'), ('특대', '+300원'), ('샷 추가 1', '+8000원')],
        total: 8400,
        count: _orderCount,
        onMinus: _orderCount > 1 ? () => setState(() => _orderCount--) : null,
        onPlus: () => setState(() => _orderCount++),
        onChangeOption: _none,
        onDelete: _none,
        onAddMenu: _none,
      ),
    ),
  ];

  static const _making = (
    title: '[접수완료] 아메리카노 1개',
    body: TextSpan(
      children: [
        TextSpan(text: '픽업번호 : '),
        TextSpan(text: '100', style: LayerPopup.strong),
        TextSpan(text: '\n상품이 제조중 입니다.'),
      ],
    ),
  );

  List<_Part> _popups() => [
    (
      '주문 알림 — 접수완료',
      _dim(LayerPopup(title: _making.title, body: _making.body, onOk: _none)),
    ),
    (
      '주문 알림 — 제조완료',
      _dim(
        const LayerPopup(
          title: '[제조완료] 아메리카노 1개',
          body: TextSpan(
            children: [
              TextSpan(text: '픽업번호 : '),
              TextSpan(text: '100', style: LayerPopup.strong),
              TextSpan(text: '\n픽업대에서 받을 수 있습니다.'),
            ],
          ),
          onOk: _none,
        ),
      ),
    ),
    (
      '버튼 두 개 — 주문내역 삭제 확인',
      _dim(
        const LayerPopup(
          title: '주문 내역에서 정말로 삭제하시겠습니까?',
          body: TextSpan(text: '삭제한 주문은 영수증도 다시 볼 수 없습니다.'),
          ok: '삭제',
          onOk: _none,
          cancel: '취소',
          onCancel: _none,
        ),
      ),
    ),
    (
      '어둠과 함께 뜨는 모습',
      AppButton.look(
        '팝업 열기',
        ButtonLook.active,
        onTap: () => appNav.popup(
          title: _making.title,
          body: _making.body,
          cancel: null,
        ),
      ),
    ),
  ];

  List<_Part> _sheets() => [
    (
      '제목 옆 작은 버튼과 아래 버튼은 선택이다',
      Container(
        padding: const EdgeInsets.only(top: 24),
        decoration: BoxDecoration(
          color: AppColors.dim,
          borderRadius: BorderRadius.circular(12),
        ),
        child: LayerSheet(
          title: '위치 설정',
          action: const SmallButton.line('수정', onTap: _none),
          bottom: AppButton.look('주소 검색', ButtonLook.active, onTap: _none),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: KeepWordsText(
              '선택한 위치에서 가까운 매장을 보여 줍니다.',
              style: AppText.item,
            ),
          ),
        ),
      ),
    ),
  ];

  List<_Part> _empties() => const [
    (
      '매장',
      EmptyView(
        icon: 'empty_store',
        title: '주변 매장이 없습니다.',
        message: '위치를 바꾸거나 검색으로 찾을 수 있습니다',
      ),
    ),
    (
      '주문내역 목록',
      EmptyView(
        icon: 'empty_orders',
        title: '주문 내역이 없습니다.',
        message: '매장에서 메뉴를 선택해 픽업 주문할 수 있습니다.',
      ),
    ),
    (
      '즐겨찾기',
      EmptyView(
        icon: 'empty_favorite',
        title: '즐겨찾는 매장이 없습니다.',
        message: '매장 화면의 찜으로 즐겨찾기에 추가합니다',
      ),
    ),
    ('장바구니', EmptyView(icon: 'empty_cart', title: '장바구니에 담은 메뉴가 없습니다.')),
  ];

  static Widget _dim(Widget popup) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.dim,
      borderRadius: BorderRadius.circular(12),
    ),
    child: popup,
  );

  static Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: children,
  );
}
