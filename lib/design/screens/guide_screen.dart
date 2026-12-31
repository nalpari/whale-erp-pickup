import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/input_box.dart';
import '../../widgets/input_text.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/layer_sheet.dart';
import '../../widgets/menu_row.dart';
import '../../widgets/motion.dart';
import '../../widgets/product_tiles.dart';
import '../../widgets/select_options.dart';
import '../../widgets/top_nav.dart';
import '../drink.dart';
import '../guide_page.dart';
import '../store_parts.dart';
import 'cart_screen.dart';
import 'components.dart';
import 'order_detail_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'sign_up_done_screen.dart';
import 'sign_up_screen.dart';

/// 새 화면을 만드는 사람이 같은 모양을 내도록 시안의 공통 규칙을 모은 화면.
/// 색 · 글자 · 시간은 코드의 값을 읽어 보이므로 값을 바꾸면 여기도 함께 바뀐다.
class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  static const _checks = [
    '시안과 나란히 놓고 비교했습니다.',
    '이미 있는 컴포넌트를 새로 만들지 않았습니다.',
    '색과 움직이는 시간을 화면에 직접 넣지 않았습니다.',
    '좌우 여백은 22이고(팝업과 바텀시트 안은 24), 묶음 사이에 회색 띠 10이 있습니다.',
    '파란 버튼은 한 화면에 하나입니다.',
    '누르는 칸은 모두 44 이상입니다.',
    '비었을 때, 오류일 때, 글이 길 때를 모두 만들었습니다.',
    '너비 320에서 글자를 2배로 키워도 넘치지 않습니다.',
    '키보드가 올라와도 입력칸이 보입니다.',
    '「동작 줄이기」를 켜도 쓸 수 있습니다.',
    '새 화면을 화면 목록에 추가했습니다.',
  ];
  final _done = List.filled(_checks.length, false);
  final _code = TextEditingController(text: '1234');

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GuidePage(
    title: '디자인 가이드',
    sections: [
      ('순서', _start()),
      ('색', _colors()),
      ('글자', _texts()),
      ('간격', _spaces()),
      ('화면 틀', _frames()),
      ('버튼', _buttons()),
      ('팝업과 시트', _layers()),
      ('상태', _states()),
      ('움직임', _motions()),
      ('문구', _words()),
      ('확인', _checklist()),
    ],
  );

  // ── 순서

  Widget _start() => _Section(
    '만드는 순서',
    lead: '새 화면도 지금까지의 시안과 같은 모양이 되도록 이 순서로 만듭니다.',
    // 메뉴 줄은 스스로 좌우 여백이 있다.
    tail: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _open('목록과 검색', const SearchSampleScreen(query: '아메리카노')),
        _open('입력하고 저장하기', const SignUpSampleScreen()),
        _open('자세한 내용 보기', const OrderDetailSampleScreen()),
        _open('설정과 메뉴 줄', const SettingsSampleScreen()),
        _open('끝났음을 알리기', const SignUpDoneSampleScreen()),
        _open('비어 있을 때', const CartSampleScreen(lines: [])),
        _open('컴포넌트 모음', const ComponentsPage(), wrap: false),
      ],
    ),
    children: [
      for (final (i, (title, body)) in const [
        ('비슷한 화면을 먼저 엽니다', '아래 목록에서 만들 화면과 가장 비슷한 것을 열고 배치를 따릅니다.'),
        ('컴포넌트를 가져다 씁니다', '없는 것만 새로 만들고, 만든 것은 컴포넌트 화면에도 추가합니다.'),
        (
          '정해진 값만 씁니다',
          '색은 AppColors, 글자는 AppText, 간격은 AppSpace, 움직임은 AppMotion에 있습니다.',
        ),
        ('확인 목록으로 마칩니다', '이 화면 맨 아래의 목록을 모두 확인합니다.'),
      ].indexed)
        _Step(i + 1, title, body),
      const _Rule(
        '모양과 문구는 시안을, 동작은 명세를 따릅니다. 둘이 다르면 디자인 가이드 화면은 '
        '시안대로 만들고, 실제 개발에서는 명세대로 동작하도록 계획 문서의 「개발할 때 적용할 것」에 기록합니다.',
      ),
      const _Rule(
        '간격과 글자 모양이 시안과 이 가이드에서 다르면 가이드의 값을 따릅니다. '
        '예를 들어 시안의 좌우 여백이 24여도 화면에는 22를 씁니다.',
      ),
      const _Label('비슷한 화면 열기'),
    ],
  );

  /// [wrap] 이 아니면 화면이 뒤로가기를 직접 처리한다.
  static Widget _open(String name, Widget screen, {bool wrap = true}) =>
      MenuRow(
        name,
        onTap: () => appNav.push<void>(
          AppScreen.search,
          args: wrap
              ? BackScope(screen: AppScreen.search, child: screen)
              : screen,
        ),
      );

  // ── 색

  Widget _colors() => const _Section(
    '색',
    lead: '바탕은 흰색과 옅은 회색이고, 파란색은 눌러야 할 것과 선택한 것에만 씁니다.',
    children: [
      _Label('글자와 버튼'),
      _Swatch(AppColors.primary, 'primary', '주요 버튼, 선택한 것, 강조할 숫자'),
      _Swatch(AppColors.ink, 'ink', '제목과 본문, 어두운 버튼'),
      _Swatch(AppColors.sub, 'sub', '보조 글, 입력칸 이름'),
      _Swatch(AppColors.hint, 'hint', '입력 힌트, 유의사항'),
      _Label('바탕과 선'),
      _Swatch(AppColors.page, 'page', '묶음 사이 띠, 회색 카드'),
      _Swatch(AppColors.soft, 'soft', '입력칸과 버튼의 테두리, 꺼진 버튼'),
      _Swatch(AppColors.tabLine, 'tabLine', '묶음의 위아래 선, 줄 사이의 선'),
      _Swatch(AppColors.dim, 'dim', '팝업과 바텀시트 뒤의 어둠'),
      _Label('뜻이 정해진 색'),
      _Swatch(AppColors.pay, 'pay', '결제 버튼, 결제 금액'),
      _Swatch(AppColors.alert, 'alert', '필수 표시, 입력 오류'),
      _Swatch(AppColors.distance, 'distance', '거리, 픽업까지 걸리는 시간'),
      _Swatch(AppColors.step, 'step', '주문 진행 단계'),
      _Rule(
        '뜻이 정해진 색은 다른 곳에 쓰지 않습니다. 여기에 없는 AppColors의 색은 '
        '화면 하나나 컴포넌트 하나를 위한 색이라 새 화면에 쓰지 않습니다.',
      ),
    ],
  );

  // ── 글자

  Widget _texts() => const _Section(
    '글자',
    lead: '글꼴은 Pretendard 하나이고, 본문의 크기는 20, 18, 16, 15, 14, 13 안에서 선택합니다.',
    children: [
      _Specimen('주변 점포', AppText.headline, 'headline', '묶음과 바텀시트의 제목'),
      _Specimen('로그아웃하시겠습니까?', AppText.popupTitle, 'popupTitle', '팝업의 제목'),
      _Specimen(
        '스위츠 복숭아 아이스티',
        AppText.nameLarge,
        'nameLarge',
        '점포와 메뉴의 큰 이름, 총금액',
      ),
      _Specimen('음료 사이즈', AppText.subTitle, 'subTitle', '묶음 안의 작은 제목'),
      _Specimen('제조완료', AppText.row, 'row', '주문 단계. 메뉴 줄은 굵기 500'),
      _Specimen('힘이나는커피생활 무교점', AppText.itemName, 'itemName', '목록의 점포와 메뉴 이름'),
      _Specimen('선택한 위치에서 가까운 매장', AppText.item, 'item', '본문'),
      _Specimen(
        '아메리카노, 요거트, 쿠키',
        AppText.itemSub,
        'itemSub',
        '보조 글, 입력칸 아래 안내',
      ),
      _Specimen('매장에서 메뉴를 선택합니다', AppText.emptyBody, 'emptyBody', '빈 화면의 둘째 줄'),
      _Rule(
        '두 줄이 될 수 있는 글은 KeepWordsText로 씁니다. 줄이 단어 중간에서 끊기지 않습니다. '
        '고객이 입력한 글만 Text로 씁니다.',
      ),
      _Rule('뱃지 12와 하단 메뉴 10처럼 컴포넌트 안에 있는 크기는 화면에 따로 쓰지 않습니다.'),
      _Rule('굵기는 400, 500, 600, 700만 있습니다. 크기를 바꾸면 자간도 크기의 -2.5%로 맞춥니다.'),
    ],
  );

  // ── 간격

  Widget _spaces() => _Section(
    '간격과 모서리',
    lead: '위치와 크기는 정수로 쓰고 그림자는 쓰지 않습니다. 구분은 선과 회색 띠로 합니다.',
    children: [
      const _Label('간격'),
      for (final (size, use) in const [
        (6.0, '필터와 탭처럼 나란한 선택 칸 사이'),
        (AppSpace.buttons, '나란한 버튼 사이, 입력칸 이름과 입력칸 사이'),
        (10.0, '묶음과 묶음 사이의 회색 띠'),
        (16.0, '입력칸과 다음 입력칸 사이'),
        (AppSpace.edge, '화면의 좌우, 묶음의 위. AppSpace.edge'),
        (AppSpace.layer, '팝업과 바텀시트 안의 좌우, 머리줄의 좌우. AppSpace.layer'),
      ])
        _Measure(
          size,
          use,
          SizedBox(
            width: size,
            height: 24,
            child: const ColoredBox(color: AppColors.primary),
          ),
        ),
      const _Label('높이'),
      for (final (size, use) in const [
        (44.0, '누르는 칸의 최소 크기. 작게 보여도 칸은 44입니다'),
        (52.0, '넓은 버튼과 입력칸'),
        (54.0, '머리줄'),
      ])
        _Measure(
          size,
          use,
          SizedBox(
            width: 24,
            height: size,
            child: const ColoredBox(color: AppColors.primary),
          ),
        ),
      const _Label('모서리'),
      for (final (radius, use) in const [
        (8.0, '필터, 결제수단처럼 나란한 칸'),
        (12.0, '넓은 버튼, 입력칸'),
        (18.0, '흰 묶음 카드'),
        (28.0, '목록의 상품 사진'),
        (32.0, '팝업, 바텀시트의 위쪽'),
        (38.0, '회원 카드처럼 크게 강조하는 카드'),
        (100.0, '뱃지, 개수'),
      ])
        _Measure(radius, use, _Corner(radius)),
    ],
  );

  // ── 화면 틀

  Widget _frames() => const _Section(
    '화면 틀',
    lead: '화면의 종류가 머리줄을 정합니다. 뒤로가기와 닫기는 한 화면에 함께 넣지 않습니다.',
    children: [
      _Part(
        '하단 메뉴로 여는 첫 화면: 뒤로가기 없음, 하단 메뉴 있음',
        _Framed(TopNav(title: '주문내역')),
      ),
      _Part(
        '이어서 들어간 화면: 왼쪽에 뒤로가기, 하단 메뉴 없음',
        _Framed(TopNav(title: '내정보 수정', onBack: noop)),
      ),
      _Part('화면을 덮는 창: 오른쪽에 닫기', _Framed(TopNav(title: '주소검색', onClose: noop))),
      _Part(
        '묶음: 흰 바탕에 위아래 선, 사이에 회색 띠 10',
        _Framed(
          SampleSections([
            StoreSection(
              top: false,
              children: [
                SectionTitle('묶음 제목'),
                SizedBox(height: 8),
                KeepWordsText('제목은 묶음 안의 맨 위에 놓습니다.', style: AppText.item),
              ],
            ),
            StoreSection(
              border: false,
              children: [
                SectionTitle('다음 묶음', count: 4),
                SizedBox(height: 8),
                KeepWordsText('개수는 제목 바로 옆에 놓습니다.', style: AppText.item),
              ],
            ),
          ], safeBottom: false),
        ),
      ),
      _Rule('머리줄은 고정하고 가운데만 스크롤합니다. 아래에 고정한 버튼은 홈 표시줄을 피해 놓습니다.'),
    ],
  );

  // ── 버튼

  Widget _buttons() => _Section(
    '버튼',
    lead: '가장 중요한 동작 하나만 파란색입니다. 나머지는 어두운색, 회색, 테두리로 낮춥니다.',
    children: [
      _Part(
        '주요 동작: 한 화면에 하나',
        AppButton.look('저장하기', ButtonLook.active, onTap: noop),
      ),
      _Part(
        '두 개를 나란히: 왼쪽이 취소, 오른쪽이 진행',
        Row(
          spacing: AppSpace.buttons,
          children: [
            Expanded(child: AppButton.look('취소', ButtonLook.line, onTap: noop)),
            Expanded(
              child: AppButton.look('확인', ButtonLook.active, onTap: noop),
            ),
          ],
        ),
      ),
      _Part(
        '파란 버튼과 다른 길: 로그인, 내려받기',
        AppButton.look('전자 영수증 다운로드', ButtonLook.dark, onTap: noop),
      ),
      _Part(
        '카드 안의 보조 동작: 중복확인, 변경하기',
        AppButton.look('변경하기', ButtonLook.gray, onTap: noop),
      ),
      _Part(
        '결제: 다른 곳에 쓰지 않음',
        AppButton.look('다시 결제하기', ButtonLook.pay, onTap: noop),
      ),
      _Part(
        '아직 누를 수 없음: onTap을 비우면 꺼짐',
        AppButton.look('회원가입', ButtonLook.active),
      ),
    ],
  );

  // ── 팝업과 시트

  Widget _layers() => _Section(
    '팝업, 바텀시트, 토스트',
    lead: '고객이 무엇을 해야 하는지에 따라 셋 중 하나를 씁니다. 눌러서 볼 수 있습니다.',
    children: [
      _Part(
        '팝업: 짧게 묻거나 꼭 알아야 할 때',
        AppButton.look(
          '팝업 열기',
          ButtonLook.gray,
          onTap: () => appNav.popup(title: '로그아웃하시겠습니까?'),
        ),
      ),
      _Part(
        '바텀시트: 선택하거나, 입력하거나, 긴 글을 읽을 때',
        AppButton.look(
          '바텀시트 열기',
          ButtonLook.gray,
          onTap: () => appNav.layerSheet<void>(const _ExampleSheet()),
        ),
      ),
      _Part(
        '토스트: 끝난 일을 알릴 때. 2초 뒤 사라짐',
        AppButton.look(
          '토스트 보기',
          ButtonLook.gray,
          onTap: () => appNav.toast('저장되었습니다.'),
        ),
      ),
      const _Rule(
        '입력칸이 있는 바텀시트는 끌어서 닫히지 않게 합니다. 입력한 내용이 있을 때 나가면 '
        '「입력한 내용이 저장되지 않습니다. 나가시겠습니까?」를 묻습니다.',
      ),
    ],
  );

  // ── 상태

  Widget _states() => _Section(
    '상태',
    lead: '내용이 있을 때의 모습만 만들지 않습니다. 아래의 경우도 함께 만듭니다.',
    children: [
      const _Part(
        '비어 있음: 남은 자리의 세로 가운데에 놓기',
        EmptyView(
          icon: 'empty_orders',
          title: '주문 내역이 없습니다',
          message: '매장에서 메뉴를 선택해 픽업 주문할 수 있습니다',
        ),
      ),
      _Part(
        '입력 오류: 붉은 테두리와 바로 아래 문구',
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InputBox(
              label: '인증번호',
              showLabel: true,
              required: true,
              error: '인증번호가 일치하지 않습니다.',
              controller: _code,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            const InputNote('인증번호가 일치하지 않습니다.', error: true),
          ],
        ),
      ),
      const _Part(
        '준비중: 사진을 어둡게 하고 글자를 얹기',
        StoreTile(
          photo: SampleDrink('coffee_iced'),
          name: '힘이나는커피생활 무교점',
          menus: '아메리카노, 요거트, 쿠키',
          favorites: 28,
          orders: 34,
          distance: '58m 도보 1분',
          closed: true,
        ),
      ),
      const _Part(
        '일시품절: 흐리게 덮고 누를 수 없게 하기',
        PriceTile(
          photo: SampleDrink('coffee_latte'),
          name: '말차코튼샷라떼',
          description: '상큼한 복숭아의 달콤함과 부드러운 복숭아요거트',
          price: 6000,
          originalPrice: 8600,
          soldOut: true,
        ),
      ),
    ],
  );

  // ── 움직임

  Widget _motions() => _Section(
    '움직임',
    lead: '짧고 조용하게 움직입니다. 무엇이 바뀌었는지 알려 줄 때만 씁니다.',
    children: [
      for (final (name, change, time) in [
        ('버튼과 카드', '누르는 동안 ${AppMotion.pressScale}배', AppMotion.press),
        ('체크, 색 바뀜', '색과 투명도', AppMotion.check),
        ('토글', '손잡이가 옆으로 이동', AppMotion.toggle),
        ('탭', '선택한 바탕이 옆으로 이동', AppMotion.tab),
        ('팝업', '${AppMotion.popupScale}배에서 커지며 나타남', AppMotion.popup),
        ('바텀시트', '아래에서 올라오고 내려감', AppMotion.sheet),
        ('토스트', '아래에서 올라오며 나타남', AppMotion.toast),
      ])
        _Line(name, change, '${time.inMilliseconds}ms'),
      const _Rule(
        '곡선은 AppMotion.curve를 씁니다. 빠르게 시작해 부드럽게 멈춥니다. 매장의 분류 이동만 travelCurve입니다.',
      ),
      const _Rule('튕기거나 흔들리는 움직임은 쓰지 않습니다. 하단 메뉴의 아이콘은 색만 바뀝니다.'),
      const _Rule(
        '이동과 크기 변화의 시간은 AppMotion.move로 넣습니다. 휴대폰의 「동작 줄이기」를 켜면 움직이지 않고 바로 바뀝니다.',
      ),
    ],
  );

  // ── 문구

  Widget _words() => _Section(
    '문구',
    lead: '사실을 짧게 씁니다. 한 화면 안에서는 끝맺음을 맞춥니다.',
    children: [
      const _Label('자리마다 쓰는 말투'),
      const _Line('결과와 확인', '저장되었습니다.', '~습니다'),
      const _Line('빈 화면', '주변 매장이 없습니다', '마침표 없음'),
      const _Line('묻는 팝업', '로그아웃하시겠습니까?', '~까?'),
      const _Line('입력 힌트', '이름을 입력해 주세요', '~해 주세요'),
      const _Label('같은 것은 같게 표기'),
      _Line('금액', won(12000), 'won()'),
      _Line('날짜와 시각', dateClock(DateTime(2026, 11, 4, 9, 18)), 'dateClock()'),
      const _Line('여러 메뉴', '아메리카노 외 2건', '외 N건'),
      const _Line('픽업번호', '#928', '# 붙임'),
      const _Line('주문을 받지 않는 매장', '준비중', '붙여 씀'),
      const _Line('팔 수 없는 메뉴', '일시품절', '「품절」 아님'),
      const _Label('쓰지 않는 말'),
      const _Line('「고르기」 대신', '선택하기'), // wording-check-ignore 규칙의 예시
      const _Line('「담습니다」 대신', '포함합니다'), // wording-check-ignore 규칙의 예시
      const _Line('「지웁니다」 대신', '삭제됩니다'), // wording-check-ignore 규칙의 예시
      const _Rule('전체 표는 저장소의 AGENTS.md 「문구」에 있습니다.'),
    ],
  );

  // ── 확인

  Widget _checklist() => _Section(
    '확인 목록',
    lead: '화면을 다 만든 뒤 하나씩 확인합니다. 이 화면을 닫으면 체크가 해제됩니다.',
    children: [
      for (final (i, text) in _checks.indexed)
        Align(
          alignment: Alignment.centerLeft,
          child: CheckOption(
            text,
            value: _done[i],
            onChanged: (on) => setState(() => _done[i] = on),
          ),
        ),
    ],
  );
}

/// 묶음 하나. 첫 묶음이 아니어도 위에 회색 띠를 넣지 않고 넓은 여백으로 나눈다.
class _Section extends StatelessWidget {
  const _Section(
    this.title, {
    required this.lead,
    required this.children,
    this.tail,
  });

  final String title;
  final String lead;
  final List<Widget> children;

  /// 화면 너비를 다 쓰는 마지막 내용.
  final Widget? tail;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpace.edge,
          32,
          AppSpace.edge,
          tail == null ? 16 : 0,
        ),
        child: _body(),
      ),
      ?tail,
    ],
  );

  Widget _body() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: KeepWordsText(title, style: AppText.headline),
      ),
      const SizedBox(height: 4),
      KeepWordsText(lead, style: AppText.item.copyWith(color: AppColors.sub)),
      const SizedBox(height: 8),
      ...children,
    ],
  );
}

/// 묶음 안의 작은 제목.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 4),
    child: Semantics(
      header: true,
      child: KeepWordsText(text, style: AppText.itemName),
    ),
  );
}

/// 설명과 실제 모양.
class _Part extends StatelessWidget {
  const _Part(this.text, this.child);

  final String text;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        KeepWordsText(text, style: AppText.itemSub),
        child,
      ],
    ),
  );
}

/// 꼭 지킬 규칙. 회색 카드다.
class _Rule extends StatelessWidget {
  const _Rule(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.page,
      borderRadius: BorderRadius.circular(12),
    ),
    child: KeepWordsText(text, style: AppText.item),
  );
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.title, this.body);

  final int number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            '$number',
            style: AppText.itemName.copyWith(color: AppColors.primary),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeepWordsText(title, style: AppText.itemName),
                KeepWordsText(
                  body,
                  style: AppText.item.copyWith(color: AppColors.sub),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// 「#4D4DDC」. 반투명이면 뒤에 불투명도를 붙인다.
String _hex(Color color) {
  final v = color.toARGB32();
  final rgb = (v & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();
  return v >>> 24 == 0xFF ? '#$rgb' : '#$rgb ${(color.a * 100).round()}%';
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.color, this.name, this.use);

  final Color color;
  final String name;
  final String use;

  @override
  Widget build(BuildContext context) => _Sample(
    sample: Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: AppColors.soft),
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    title: use,
    code: 'AppColors.$name  ${_hex(color)}',
  );
}

/// 왼쪽에 모양, 오른쪽에 쓰는 곳과 코드 이름.
class _Sample extends StatelessWidget {
  const _Sample({required this.sample, required this.title, this.code});

  final Widget sample;
  final String title;
  final String? code;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        spacing: 14,
        children: [
          sample,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeepWordsText(title, style: AppText.item),
                if (code case final code?) Text(code, style: AppText.itemSub),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// 글자를 실제 모양으로 보이고 아래에 크기와 굵기를 적는다.
class _Specimen extends StatelessWidget {
  const _Specimen(this.text, this.style, this.name, this.use);

  final String text;
  final TextStyle style;
  final String name;
  final String use;

  @override
  Widget build(BuildContext context) {
    final size = style.fontSize!.round();
    final weight = (style.fontWeight ?? FontWeight.w400).value;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.tabLine)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 2,
          children: [
            KeepWordsText(text, style: style),
            KeepWordsText(
              '$use\nAppText.$name  크기 $size, 굵기 $weight',
              style: AppText.itemSub,
            ),
          ],
        ),
      ),
    );
  }
}

/// 숫자 하나와 그 크기의 그림.
class _Measure extends StatelessWidget {
  const _Measure(this.size, this.use, this.sample);

  final double size;
  final String use;
  final Widget sample;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        spacing: 12,
        children: [
          SizedBox(width: 48, child: Center(child: sample)),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 28),
            child: Text('${size.round()}', style: AppText.itemName),
          ),
          Expanded(child: KeepWordsText(use, style: AppText.item)),
        ],
      ),
    ),
  );
}

/// 왼쪽 위 모서리의 둥근 정도.
class _Corner extends StatelessWidget {
  const _Corner(this.radius);

  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
      color: AppColors.page,
      border: Border.all(color: AppColors.primary),
      // 48 칸에서는 24 보다 크면 모두 원이라 한쪽 모서리만 둥글게 한다.
      borderRadius: BorderRadius.only(topLeft: Radius.circular(radius)),
    ),
  );
}

/// 이름, 예시, 짧은 설명이 있는 한 줄.
class _Line extends StatelessWidget {
  const _Line(this.name, this.example, [this.note]);

  final String name;
  final String example;
  final String? note;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.tabLine)),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeepWordsText(name, style: AppText.itemSub),
                KeepWordsText(example, style: AppText.item),
              ],
            ),
          ),
          if (note case final note?)
            Expanded(
              flex: 2,
              child: KeepWordsText(
                note,
                textAlign: TextAlign.right,
                style: AppText.itemSub,
              ),
            ),
        ],
      ),
    ),
  );
}

/// 화면의 일부를 테두리 안에 보인다. 누르는 동작은 보여 주기만 한다.
class _Framed extends StatelessWidget {
  const _Framed(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    foregroundDecoration: BoxDecoration(
      border: Border.all(color: AppColors.soft),
      borderRadius: BorderRadius.circular(12),
    ),
    child: ClipRRect(borderRadius: BorderRadius.circular(12), child: child),
  );
}

class _ExampleSheet extends StatelessWidget {
  const _ExampleSheet();

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: '바텀시트 제목',
    bottom: AppButton.look(
      '확인',
      ButtonLook.active,
      // 닫히는 동안 다시 눌러도 아래 화면이 닫히지 않게 한다.
      onTap: () {
        if (ModalRoute.isCurrentOf(context) ?? true) appNav.close();
      },
    ),
    child: const Padding(
      padding: EdgeInsets.only(top: 24 - itemTrim, bottom: 34 - itemTrim),
      child: KeepWordsText(
        '제목과 버튼은 고정되고, 내용이 길면 이 부분만 스크롤됩니다.',
        style: AppText.item,
      ),
    ),
  );
}
