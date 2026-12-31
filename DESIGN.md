---
name: WHALE 픽업
description: 가까운 점포에서 미리 주문하고 받아 가는 고객 앱. 흰 바탕, 회색 띠, 파란 버튼 하나.
colors:
  primary: "#4D4DDC"
  ink: "#172236"
  sub: "#526077"
  hint: "#69758A"
  muted: "#667389"
  page: "#F4F6FA"
  readonly: "#F8F9FC"
  soft: "#DAE1EA"
  tabLine: "#E9EDF3"
  cardEdge: "#E6ECF3"
  dim: "#00000080"
  pay: "#F34A5A"
  alert: "#DC2F43"
  distance: "#C2570F"
  step: "#2F83E4"
  dark: "#1A1A1A"
  white: "#FFFFFF"
typography:
  headline: { fontFamily: Pretendard, fontSize: 20px, fontWeight: 700, lineHeight: 1.5, letterSpacing: -0.5px }
  popupTitle: { fontFamily: Pretendard, fontSize: 18px, fontWeight: 700, lineHeight: 1.5, letterSpacing: -0.45px }
  nameLarge: { fontFamily: Pretendard, fontSize: 18px, fontWeight: 700, lineHeight: 1.5, letterSpacing: -0.45px }
  subTitle: { fontFamily: Pretendard, fontSize: 16px, fontWeight: 600, lineHeight: 1.5, letterSpacing: -0.4px }
  row: { fontFamily: Pretendard, fontSize: 16px, fontWeight: 400, lineHeight: 1.5, letterSpacing: -0.4px }
  itemName: { fontFamily: Pretendard, fontSize: 15px, fontWeight: 600, lineHeight: 1.5, letterSpacing: -0.375px }
  item: { fontFamily: Pretendard, fontSize: 15px, fontWeight: 400, lineHeight: 1.5, letterSpacing: -0.375px }
  itemSub: { fontFamily: Pretendard, fontSize: 14px, fontWeight: 400, lineHeight: 1.5, letterSpacing: -0.35px }
  popupBody: { fontFamily: Pretendard, fontSize: 14px, fontWeight: 400, lineHeight: 1.5, letterSpacing: -0.35px }
  emptyBody: { fontFamily: Pretendard, fontSize: 13px, fontWeight: 400, lineHeight: 1.5, letterSpacing: -0.325px }
spacing:
  choice: 6px
  buttons: 8px
  label: 8px
  band: 10px
  field: 16px
  edge: 22px
  layer: 24px
rounded:
  choice: 8px
  control: 12px
  card: 18px
  photo: 28px
  layer: 32px
  feature: 38px
  pill: 100px
components:
  button-active: { backgroundColor: "{colors.primary}", textColor: "{colors.white}", rounded: "{rounded.control}", height: 52px }
  button-dark: { backgroundColor: "{colors.ink}", textColor: "{colors.white}", rounded: "{rounded.control}", height: 52px }
  button-gray: { backgroundColor: "{colors.soft}", textColor: "{colors.ink}", rounded: "{rounded.control}", height: 52px }
  button-line: { backgroundColor: "{colors.white}", textColor: "{colors.ink}", rounded: "{rounded.control}", height: 52px }
  button-pay: { backgroundColor: "{colors.pay}", textColor: "{colors.white}", rounded: "{rounded.control}", height: 52px }
  button-disabled: { backgroundColor: "{colors.soft}", textColor: "{colors.muted}", rounded: "{rounded.control}", height: 52px }
  input: { backgroundColor: "{colors.white}", textColor: "{colors.ink}", typography: "{typography.item}", rounded: "{rounded.control}", height: 52px, padding: 13px }
  popup: { backgroundColor: "{colors.white}", rounded: "{rounded.layer}", width: 275px }
---

# Design System: WHALE 픽업

새 화면을 만들거나 화면을 수정하는 사람과 AI 가 먼저 읽는 문서다. 이 문서의 값과 컴포넌트만으로 만들면 지금까지의 화면과 같은 모양이 된다.

**기준이 서로 다를 때**

1. 색 · 글자 · 간격 · 움직임의 값은 코드(`lib/widgets/app_theme.dart` · `lib/widgets/motion.dart`)가 원본이다. 이 문서와 다르면 코드를 따르고 이 문서를 수정한다.
2. 간격과 글자는 Figma 시안보다 이 문서가 먼저다. 시안의 좌우 여백이 24 여도 화면에는 22 를 쓴다.
3. 그 밖의 모양과 문구는 Figma 시안을, 동작은 명세 보관소 whale-erp-pickup 을 따른다. 둘이 다르면 디자인 가이드 화면(`lib/design/`)은 시안대로 만들고, 실제 개발에서는 명세대로 동작하도록 `docs/plans/2026-12-28-디자인-가이드.md` 의 「개발할 때 적용할 것」에 기록한다.

**실제 모양 보기**: 앱을 개발용으로 실행하고 「디자인」 버튼을 누른다. 「디자인 가이드」 · 「컴포넌트」와 시안을 옮긴 화면이 모두 있다.

## Overview

가까운 점포에서 미리 주문하고 기다리지 않고 받아 가는 앱이다. 바탕은 희고, 묶음은 회색 띠로 나누고, 가장 중요한 버튼 하나만 파랗다.

- 평평하다. 그림자가 없고 선과 회색 띠로 구분한다.
- 조용하다. 움직임은 짧고 튕기지 않는다.
- 크게 눌린다. 누르는 칸은 44 이상이다.
- 큰 글자에서도 쓸 수 있다. 너비 320 에서 글자를 2배로 키워도 넘치지 않는다.

### 만드는 순서

1. 아래 표에서 가장 비슷한 화면의 코드를 읽고 배치를 따른다.
2. 「Components」에 있는 위젯을 쓴다. 없는 것만 새로 만든다. 두 화면 이상에서 쓰면 `lib/widgets/` 에 넣고 컴포넌트 화면(`lib/design/screens/components.dart`)에도 추가한다. 한 화면에서만 쓰면 그 화면 파일 안에 만든다.
3. 색은 `AppColors`, 글자는 `AppText`, 간격은 `AppSpace`, 움직임은 `AppMotion` 으로 넣는다.
4. 맨 아래 확인 목록으로 마친다.

| 만들 화면 | 참고할 코드(`lib/design/screens/`) |
|---|---|
| 목록과 검색 | `search_screen.dart` · `favorites_screen.dart` |
| 입력하고 저장하기 | `sign_up_screen.dart` · `edit_info_screen.dart` |
| 자세한 내용 보기 | `order_detail_screen.dart` · `store_info_screen.dart` |
| 선택하고 장바구니에 넣기 | `menu_detail_screen.dart` |
| 여러 묶음과 결제 | `cart_screen.dart` |
| 설정과 메뉴 줄 | `settings_screen.dart` · `my_page_screen.dart` |
| 끝났음을 알리기 · 실패를 알리기 | `sign_up_done_screen.dart` · `pay_failed_screen.dart` |
| 화면을 덮는 창 | `address_screen.dart` · `receipt_screen.dart` |

### 실제 화면과 참고용 화면

- **실제 화면**은 `docs/화면-추가.md` 의 순서대로 `ScreenFrame` 으로 감싸고 `appNav` 로 이동한다. `lib/design/` 은 import 하지 않는다. 거기에만 있는 조각(`StoreSection` · `SectionTitle` · `SearchInput` · `FilterBar` 등)이 필요하면 `lib/widgets/` 로 옮기고 참고용 화면도 옮긴 것을 쓰게 한다. 목록 화면의 묶음 · 검색칸 · 필터 줄 · 정렬 시트 · 결과 없음 · 주소 줄은 `lib/widgets/store_list.dart` 로 옮겼다.
- **참고용 화면**은 `lib/design/screens/` 에 만들고 `lib/design/design_app.dart` 의 `_designs` 에 한 줄을 넣는다. 틀은 `SampleFrame` + `TopNav` 다.
- 실제 화면의 머리줄 · 입력 중에 나갈 때 묻는 창 · 토스트는 `lib/navigation/` 의 공통 코드가 만들고 참고용 화면과 모양이 같다. `ScreenFrame` 의 머리줄은 `TopNav` 이고, `dirty: true` 는 레이어 팝업으로 묻는다. 바꿀 때는 공통 코드에서 한 번에 바꾼다.
- `appNav.confirm` · `alert` 도 `appNav.popup` 과 같은 레이어 팝업으로 보인다(문구가 제목 자리에 온다). 새 화면에는 본문을 받는 `appNav.popup` 을 쓴다.
- 이미 있는 회원 화면(`lib/member/`)은 `lib/widgets/form_parts.dart` 의 옛 위젯(`FormCard` · `AppField` · `CheckRow` · `SheetBody` 등)을 쓴다. 새 화면에는 이 문서의 위젯을 쓴다. 두 위젯을 하나로 합치는 일은 아직 하지 않았다.

## Colors

바탕은 흰색과 옅은 회색이다. 파란색은 눌러야 할 것과 선택한 것에만 쓴다.

| 이름(`AppColors.`) | 값 | 쓰는 곳 |
|---|---|---|
| `primary` | #4D4DDC | 주요 버튼, 선택한 것, 강조할 숫자, 입력 중인 칸의 테두리 |
| `ink` | #172236 | 제목과 본문, 어두운 버튼 |
| `sub` | #526077 | 보조 글, 입력칸 이름 |
| `hint` | #69758A | 입력 힌트, 유의사항 |
| `page` | #F4F6FA | 묶음 사이 띠, 회색 카드, 검색칸 |
| `soft` | #DAE1EA | 입력칸과 버튼의 테두리, 꺼진 버튼 |
| `tabLine` | #E9EDF3 | 묶음의 위아래 선, 줄 사이의 선 |
| `dim` | 검정 50% | 팝업과 바텀시트 뒤의 어둠 |
| `pay` | #F34A5A | 결제 버튼, 결제 금액 |
| `alert` | #DC2F43 | 필수 표시, 입력 오류 |
| `distance` | #C2570F | 거리, 픽업까지 걸리는 시간 |
| `step` | #2F83E4 | 주문 진행 단계 |

- `pay` · `alert` · `distance` · `step` 은 뜻이 정해진 색이다. 다른 곳에 쓰지 않는다.
- 표에 없는 `AppColors` 의 색은 화면 하나나 컴포넌트 하나를 위한 색이다. 새 화면에 쓰지 않는다.

## Typography

글꼴은 Pretendard 하나다. 줄 높이는 1.5, 자간은 크기의 -2.5%, 굵기는 400 · 500 · 600 · 700 만 쓴다.

| 이름(`AppText.`) | 크기 / 굵기 | 쓰는 곳 |
|---|---|---|
| `headline` | 20 / 700 | 묶음과 바텀시트의 제목 |
| `popupTitle` | 18 / 700 | 팝업의 제목 |
| `nameLarge` | 18 / 700 | 점포와 메뉴의 큰 이름, 총금액 |
| `subTitle` | 16 / 600 | 묶음 안의 작은 제목 |
| `row` | 16 / 400 | 주문 단계. 메뉴 줄은 굵기 500 |
| `itemName` | 15 / 600 | 목록의 점포와 메뉴 이름 |
| `item` | 15 / 400 | 본문 |
| `itemSub` | 14 / 400 | 보조 글, 입력칸 아래 안내 |
| `popupBody` | 14 / 400 | 팝업의 본문 |
| `emptyTitle` · `emptyBody` | 20 / 700 · 13 / 400 | 빈 화면의 첫째 줄 · 둘째 줄 |

- 색이나 굵기만 다르면 `AppText.item.copyWith(...)` 로 바꾼다. 크기를 새로 만들지 않는다.
- 두 줄이 될 수 있는 글은 `Text` 대신 `KeepWordsText` 로 쓴다. 줄이 단어 중간에서 끊기지 않는다. 고객이 입력한 글만 `Text` 로 쓴다.
- 뱃지 12 와 하단 메뉴 10 은 컴포넌트 안에만 있는 크기다. 화면에 따로 쓰지 않는다.
- `title` · `tab` · `name` · `section` · `strong` · `small` · `badge` · `body` · `label` · `note` 는 시안 전에 만든 글자다. 새 화면에 쓰지 않는다.

## Layout

위치와 크기는 정수로 쓴다.

| 간격 | 쓰는 곳 |
|---|---|
| 6 | 필터와 탭처럼 나란한 선택 칸 사이 |
| 8 `AppSpace.buttons` · `AppSpace.label` | 나란한 버튼 사이 · 입력칸 이름과 입력칸 사이. 흰 카드와 흰 카드 사이도 8 이다 |
| 10 | 묶음과 묶음 사이의 회색 띠 |
| 16 | 입력칸과 다음 입력칸 사이 |
| 20 | 흰 카드의 안쪽(아래만 32), 마지막 카드와 버튼 사이 |
| 22 `AppSpace.edge` | 화면의 좌우, 묶음의 위 |
| 24 `AppSpace.layer` | 팝업과 바텀시트 안의 좌우, 머리줄의 좌우 |
| 28 | 묶음의 아래 |

| 높이 | 쓰는 곳 |
|---|---|
| 44 | 누르는 칸의 최소 크기. 작게 보여도 칸은 44 다. 선택지가 나오는 바텀시트의 줄만 시안대로 37 이다 |
| 52 | 넓은 버튼, 입력칸, 선택 칸 |
| 54 | 머리줄 |

- 높이는 고정하지 않고 `minHeight` 로 넣는다. 글자가 커지면 칸이 함께 커진다.
- `AppSpace.side` · `gap` 은 시안 전에 만든 값이다. 새 화면에 쓰지 않는다.

### 화면 틀

| 화면 | 머리줄 | 하단 메뉴 |
|---|---|---|
| 하단 메뉴로 여는 첫 화면 | 제목만. 뒤로가기 없음 | 있음 |
| 이어서 들어간 화면 | 왼쪽에 뒤로가기 | 없음 |
| 화면을 덮는 창 | 오른쪽에 닫기(X) | 없음 |

- 뒤로가기와 닫기는 한 화면에 함께 넣지 않는다.
- 머리줄은 고정하고 가운데만 스크롤한다. 장바구니처럼 아래에 고정한 버튼이 있으면 목록만 스크롤한다.
- 아래에 고정한 버튼은 홈 표시줄을 피하고, 키보드가 올라오면 그 위로 올라간다.
- 묶음은 흰 바탕에 위아래 선(`tabLine`)이 있고 사이에 회색 띠 10 이 있다. 제목은 묶음 안의 맨 위에, 개수는 제목 바로 옆에 놓는다.
- 입력이 많은 화면은 회색 바탕(`page`) 위에 흰 카드(`WhiteCard`)를 놓는다.

### 버튼의 자리

| 화면 | 자리 |
|---|---|
| 입력하고 저장하기 | 마지막 흰 카드의 20 아래. 내용과 함께 스크롤한다 |
| 메뉴상세, 영수증 | 화면 아래에 고정. 위에 선(`tabLine`)이 있고 여백은 위 11, 아래 12 다 |
| 장바구니처럼 긴 화면의 결제 | 아래에 떠 있다가 제자리에서 멈춤(`DockScroll`) |
| 바텀시트 | 시트 아래에 고정(`LayerSheet` 의 `bottom`) |

### 실제 화면의 뼈대

입력하고 저장하는 화면이다. 바탕은 `ScreenFrame` 의 기본값인 회색(`page`)이다.

```dart
ScreenFrame(
  screen: AppScreen.search, // lib/navigation/screens.dart 에 등록한 화면
  title: '받는 사람',
  dirty: _changed, // 입력한 값이 있으면 나가기 전에 묻는다
  // 빈 곳을 눌러도 키보드를 내리게 하려면 GestureDetector 로 감싼다(sign_up_screen.dart).
  child: SingleChildScrollView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: const EdgeInsets.all(AppSpace.edge),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WhiteCard(
          children: [
            InputBox(
              label: '이름',
              showLabel: true,
              required: true,
              hint: '이름을 입력해 주세요',
              controller: _name,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AppButton.look(
          '저장하기',
          ButtonLook.active,
          onTap: _changed ? _save : null, // 비우면 꺼진 모양
        ),
      ],
    ),
  ),
)
```

## Motion

짧고 조용하게 움직인다. 무엇이 바뀌었는지 알려 줄 때만 쓴다. 시간과 곡선은 `AppMotion` 에만 있다.

| 대상 | 변화 | 시간 |
|---|---|---|
| 버튼과 카드 | 누르는 동안 0.97 배(`Tappable` · `PressScale`) | `press` 120ms |
| 체크, 색 바뀜, 입력칸 테두리 | 색과 투명도 | `check` · `field` 150ms |
| 하단 메뉴 | 아이콘과 글자의 색만 | `menu` 160ms |
| 토글 | 손잡이가 옆으로 이동 | `toggle` 200ms |
| 탭 | 선택한 바탕이 옆으로 이동 | `tab` 220ms |
| 펼치고 접기 | 높이와 투명도(`Reveal`) | `reveal` 200ms |
| 팝업 | 0.95 배에서 커지며 나타남 | `popup` 200ms |
| 바텀시트 · 토스트 | 아래에서 올라옴 | `sheet` · `toast` 250ms |

- 곡선은 `AppMotion.curve` 다. 매장의 분류 이동만 `travelCurve` 를 쓴다.
- 튕기거나 흔들리는 움직임은 쓰지 않는다.
- 이동과 크기 변화의 시간은 `AppMotion.move(context, ...)` 로 넣는다. 「동작 줄이기」를 켜면 움직이지 않고 바로 바뀐다.

## Elevation & Depth

그림자를 쓰지 않는다. `elevation` 은 0 이다. 앞뒤는 회색 띠, 1 두께의 선, 팝업과 바텀시트 뒤의 어둠(`dim`)으로만 구분한다.

## Shapes

| 모서리 | 쓰는 곳 |
|---|---|
| 8 | 필터, 결제수단처럼 나란한 칸 |
| 12 | 넓은 버튼, 입력칸, 검색칸, 탭 |
| 18 | 흰 묶음 카드 |
| 28 | 목록의 상품 사진 |
| 32 | 팝업, 바텀시트의 위쪽 |
| 38 | 회원 카드처럼 크게 강조하는 카드 |
| 100 | 뱃지, 개수 |

아이콘은 `AppIcon('이름')` 으로 `assets/icons/` 의 그림을 쓴다. 새 아이콘은 Figma 원본을 1~4배 PNG 로 넣는다. 비슷한 모양을 새로 그리거나 Material 아이콘으로 대신하지 않는다.

## Components

위젯은 `lib/widgets/` 에 있다. 기본 위젯은 컴포넌트 화면에서, 나머지는 그 위젯을 쓰는 화면에서 눌러 볼 수 있다. 넣을 수 있는 값은 위젯 파일의 설명을 읽는다.

### 버튼

가장 중요한 동작 하나만 파란색이다. `AppButton.look('이름', ButtonLook.…, onTap: …)` 로 만든다.

| 모양 | 쓰는 곳 |
|---|---|
| `active` | 주요 동작. 한 화면에 하나 |
| `line` | 두 개를 나란히 놓을 때 왼쪽의 취소. 혼자 놓는 낮은 동작(영수증 보기, 주문 취소) |
| `dark` | 파란 버튼과 다른 길. 로그인, 내려받기 |
| `gray` | 카드 안의 보조 동작. 중복확인, 변경하기 |
| `pay` | 결제에만 쓴다 |
| `darkSmall` · `lineSmall` | 모서리 8, 글자 14 의 버튼 |

- 두 개를 나란히 놓으면 왼쪽이 취소, 오른쪽이 진행이다.
- 아직 누를 수 없으면 `onTap` 을 비운다. 버튼을 숨기지 않는다.
- `AppButton()` · `AppButton.outline()` · `.dark()` · `.soft()` 은 시안 전에 만든 모양이다. 새 화면에 쓰지 않는다.

### 입력과 선택

| 할 일 | 위젯 |
|---|---|
| 글자 입력 | `InputBox`. 비밀번호 `password`, 지우기 `clearable`, 남은 시간 `timeLeft`, 바꿀 수 없는 값 `fixed` |
| 입력칸 이름 · 아래 안내와 오류 | `InputTitle` · `InputNote` |
| 여러 줄 입력 | `InputBox(lines: 5)`. 글자 수는 칸 아래 오른쪽에 `itemSub` 로 「0/500」처럼 보인다 |
| 눌러서 선택지를 여는 칸 | `SelectBox`. 이름이 없으므로 위에 `InputTitle` 을 8 간격으로 놓는다. 선택하기 전에는 「문의 유형 선택」처럼 쓴다 |
| 선택지가 나오는 바텀시트 | `LayerSheet` 안에 글자만 한 줄씩 놓는다. 선택한 줄은 `itemName` 에 `primary`, 나머지는 `item` 이다. 줄 간격은 시안의 37 을 따른다. 누르면 바로 선택하고 닫힌다. 모양은 `lib/design/store_parts.dart` 의 `openSortSheet` 을 따른다 |
| 체크 · 하나만 선택 | `CheckOption` · `RadioOption` |
| 켜고 끄기 | 입력 화면 안은 `ToggleOption`, 켜면 바로 저장되는 설정 화면은 `SettingRow` |
| 네모 칸에서 하나 · 넓은 칸에서 여러 개 | `ChoiceBox` · `ChoiceRow` |
| 화면의 내용을 바꾸는 탭(아이디 찾기 · 비밀번호 찾기) | `SegmentTab` |
| 같은 목록에서 일부만 보는 칸(주문 상태, 영업중) | 높이 52, 모서리 8, 사이 6 의 칸. `lib/design/order_tabs.dart` · `FilterBar` 의 모양을 따른다 |
| 수량 | `CountStepper.filled`, 옵션 줄 안은 `CountStepper.small` |
| 결제수단 · [결제하기] · 금액이 있는 시트 버튼 | `PayBox` · `PayButton` · `AmountButton` |

### 이동과 묶음

| 할 일 | 위젯 |
|---|---|
| 머리줄 · 장바구니 | `TopNav` · `CartButton`(사진 위는 `.round`) |
| 하단 메뉴 | `BottomNav` |
| 메뉴 한 줄 | `MenuRow`, 마지막 줄은 `MenuRow.last` |
| 흰 카드 · 회원 카드 | `WhiteCard` · `MemberCard` |
| 작은 버튼 · 새로고침 | `SmallButton` · `RefreshButton` |
| 떠 있다가 제자리에서 멈추는 버튼 | `DockScroll` · `DockSlot` |
| 사진 · 로고 | `AppPhoto`(서버 사진) · `PickupLogo` |
| 화면 맨 아래 정보 | `AppFooter` |

### 목록

- 화면의 순서는 검색칸이나 필터 묶음, 회색 띠 10, 목록 묶음이다. 실제 화면에서는 `ScreenFrame` 의 회색 바탕 위에 흰 묶음을 놓고 사이를 10 비우면 띠가 된다.
- 개수는 묶음에 제목이 있으면 `SectionTitle` 에, 검색 결과면 `ResultCount`(「검색 결과 6건」)에 넣는다.
- 목록 전체에 하는 동작(수정, 모두 삭제)은 제목 줄의 오른쪽 끝에 `SmallButton.line` 으로 놓는다.
- 사진이 없는 줄은 위아래 16, 줄 사이는 `tabLine` 선이다. 이름은 `itemName`, 설명과 날짜는 `itemSub` 다.
- 읽지 않은 줄은 이름이 `itemName` 이고 옆에 `primary` 점 6 이 있다. 읽으면 이름이 `item` 이 되고 점이 사라진다.

### 점포, 메뉴, 주문

| 보일 것 | 위젯 |
|---|---|
| 점포 카드 · 옆으로 넘기는 점포 카드 | `StoreTile` · `SearchTile` |
| 다시 주문할 점포 | `ReorderTile` |
| 메뉴와 금액 | `PriceTile` |
| 장바구니의 메뉴 · 주문내역의 주문 | `OrderTile` · `HistoryTile` |
| 주문 진행 단계 | `OrderSteps` |
| 뱃지 · 준비중 · 개수 | `Badges(tall: true)` · `ClosedBadge` · `SectionCount` |

### 팝업, 바텀시트, 토스트

| 고객이 할 일 | 쓰는 것 |
|---|---|
| 짧은 질문에 답하거나 꼭 알아야 할 때 | 팝업 `appNav.popup(title: …)`. 확인이면 `true` 를 받는다 |
| 선택하거나, 입력하거나, 긴 글을 읽을 때 | 바텀시트 `appNav.layerSheet(LayerSheet(…))` |
| 끝난 일을 알릴 때. 2초 뒤 사라짐 | 토스트 `appNav.toast('저장되었습니다.')`. 화면을 닫는다면 닫은 뒤에 띄운다 |

- 팝업은 [취소]와 [확인]이 기본이다. 알리기만 할 때는 `cancel: null` 로 [확인]만 보인다. 본문은 `body: const TextSpan(text: …)` 로 넣는다.
- 진행 버튼에는 할 일을 쓴다. 삭제를 물으면 `ok: '삭제'`, 나갈지 물으면 `ok: '나가기'` 다. 되돌릴 수 없는 동작도 버튼 색은 같다.
- 내용이 길면 내용만 스크롤하고 제목과 버튼은 늘 보인다.
- 가입과 주문처럼 다음 할 일이 있는 큰 흐름의 끝만 완료 화면을 만든다. 나머지는 토스트로 알린다.
- 입력칸이 있는 바텀시트는 끌어서 닫히지 않게 `drag: false` 를 넣는다.
- 입력한 내용이 있을 때 나가면 「입력한 내용이 저장되지 않습니다. 나가시겠습니까?」를 묻는다.

### 상태

내용이 있을 때의 모습만 만들지 않는다.

| 상태 | 모양 |
|---|---|
| 비어 있음 | `EmptyView`. 화면에 그것만 있으면 머리줄과 하단 메뉴를 제외한 자리의 세로 가운데에, 검색칸이나 필터 아래의 묶음이면 묶음 안(위 18, 아래 40)에 놓는다 |
| 빈 화면의 아이콘 | `empty_store` · `empty_favorite` · `empty_orders` · `empty_cart`. 맞는 것이 없으면 새 아이콘을 디자이너에게 요청하고, 그 전에는 가장 가까운 것을 쓴다 |
| 입력 오류 | 붉은 테두리(`error`)와 바로 아래 문구(`InputNote(error: true)`) |
| 준비중인 점포 | `closed: true`. 사진을 어둡게 하고 글자를 얹는다 |
| 일시품절인 메뉴 | `soldOut: true`. 흐리게 덮고 누를 수 없다 |
| 서버 응답을 기다림 | `ScreenFrame(busy: true)`. 누르기와 뒤로가기를 막는다 |

### 문구

사실을 짧게 쓰고, 한 화면 안에서는 끝맺음을 맞춘다. 쓰지 않는 말의 표는 `AGENTS.md` 「문구」에 있다.

| 자리 | 표기 |
|---|---|
| 결과와 확인 | 저장되었습니다. |
| 빈 화면(목록 없음 · 결과 없음) | 주변 매장이 없습니다 — 마침표 없음. 오류 · 확인창 · 토스트는 마침표 그대로 |
| 묻는 팝업 | 로그아웃하시겠습니까? |
| 입력 힌트 | 이름을 입력해 주세요 |
| 금액 | 12,000원 — `won()` |
| 날짜와 시각 | 26.11.04 09:18 — `dateClock()` |
| 여러 메뉴 | 아메리카노 외 2건 |
| 픽업번호 | #928 |
| 주문을 받지 않는 점포 · 팔 수 없는 메뉴 | 준비중 · 일시품절 |

화면의 예시 값은 가짜만 쓴다. 이름은 홍길동, 이메일은 hong@example.com, 휴대폰 번호는 010 0000 0000 이다.

## Do's and Don'ts

### Do

- 비슷한 화면의 코드를 먼저 읽고 같은 위젯과 같은 간격을 쓴다.
- 비었을 때, 오류일 때, 글이 길 때를 함께 만든다.
- 이동 · 뒤로가기 · 팝업은 `appNav` 로만 처리한다.
- 아이콘만 있는 버튼에는 화면 낭독기가 읽을 이름(`label`)을 넣는다.

### Don't

- 화면 코드에 색(`Color(0x…)`), 글자 크기, 움직이는 시간을 직접 넣지 않는다. 화면의 좌우 여백도 숫자 대신 `AppSpace.edge` 로 넣는다.
- 그림자와 튕기는 움직임을 넣지 않는다.
- 파란 버튼을 한 화면에 두 개 넣지 않는다.
- 있는 컴포넌트와 비슷한 것을 화면 안에 새로 만들지 않는다.
- 시안에 있는 가짜 상태 표시줄과 홈 막대를 그리지 않는다.

### 확인 목록

- [ ] 시안과 나란히 놓고 비교했다.
- [ ] 이미 있는 컴포넌트를 새로 만들지 않았다.
- [ ] 색과 움직이는 시간을 화면에 직접 넣지 않았다.
- [ ] 좌우 여백은 22(팝업과 바텀시트 안은 24)이고, 묶음 사이에 회색 띠 10 이 있다.
- [ ] 파란 버튼은 한 화면에 하나다.
- [ ] 누르는 칸은 44 이상이다(선택지 바텀시트의 줄은 37).
- [ ] 비었을 때, 오류일 때, 글이 길 때를 모두 만들었다.
- [ ] 너비 320 에서 글자를 2배로 키워도 넘치지 않는다.
- [ ] 키보드가 올라와도 입력칸이 보인다.
- [ ] 「동작 줄이기」를 켜도 쓸 수 있다.
- [ ] 참고용 화면이면 화면 목록에 추가했다.
- [ ] `flutter analyze` · `flutter test` · `node .github/scripts/wording-check.mjs` 를 통과했다.
