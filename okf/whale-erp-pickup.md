---
type: Application
title: Whale ERP Pickup
description: Flutter 픽업오더 고객 앱(Whale ERP, Android · iOS). 앱 전용, 화면은 모두 Flutter.
resource: https://github.com/nalpari/whale-erp-pickup
tags: [erp, pickup, flutter]
sources:
  - { id: pubspec, resource: ../pubspec.yaml, title: Dependency manifest }
  - { id: lib-dir, resource: ../lib, title: App entry }
  - { id: store-dir, resource: ../lib/store, title: Store screens }
  - { id: cart-dir, resource: ../lib/cart, title: Cart }
  - { id: home-dir, resource: ../lib/home, title: Home and location }
  - { id: design-md, resource: ../DESIGN.md, title: Design system }
generated: { by: claude-code/opus-5.5, at: 2026-12-31T02:03:21Z }
---

# Stack

| Piece         | Version | Notes                                              |
|---------------|---------|----------------------------------------------------|
| Flutter       | stable  | Android · iOS 만. 웹 · 데스크톱 타깃 없음.          |
| Dart SDK      | ^3.13.7 | `pubspec.yaml` `environment.sdk`.                   |
| flutter_secure_storage | ^11.2.0 | 로그인 토큰 저장(Keychain · Keystore). Android 자동 백업은 끈다. iOS 는 앱을 삭제해도 Keychain 이 유지되어 설치 뒤 첫 실행에서 삭제한다(`ios/Runner/AppDelegate.swift`). |
| flutter_lints | ^6.0.0  | `analysis_options.yaml`(build · android · ios 제외). |
| http          | ^1.6.0  | 서버 호출부(`lib/api/api_client.dart`).              |
| url_launcher  | ^6.3.3  | 지도 창의 [카카오맵에서 보기] · 매장전화 · SNS 를 앱 밖으로 연다. |
| webview_flutter | ^4.14.1 | 점포 지도 창의 지도 칸 하나만 서버의 카카오 지도 페이지를 띄운다(창 안에서는 그 페이지만 연다). 그 밖의 화면은 웹뷰를 쓰지 않는다. |
| geolocator    | ^14.2.0 | 현재 위치 · 위치 권한 · 대략적인 위치 여부. 좌표는 서버로 보내지 않는다. |
| webview_flutter | ^4.14.1 | 이니시스 결제창 웹뷰(`webview_flutter_android` 로 쿠키 · 섞인 콘텐츠 설정). |
| shared_preferences | ^2.5.6 | 기기 저장: 마지막 주소 · 비회원 위치기반서비스 동의 · 확인자료 · 일시 중지 · 비회원 장바구니. |

직원 근무 앱(`whale-erp-staff-mobile-app`)과 같은 기본 설정(최소 OS · 휴대전화 전용 · 세로 고정 · 출시 서명)이다.

# Layout

* `lib/main.dart` - 앱 진입점. `AppScreen` 마다 화면을 만드는 `_build` 가 있다. 로그인이 유효하면 홈, 아니면 로그인 화면으로 시작한다. 개발용 실행에서만 디자인 가이드로 가는 버튼(`lib/design/design_switch.dart`)으로 앱을 감싼다.
* `lib/store/` - 점포 메인 · 점포 정보 · 메뉴 상세(PL-STRMAI · PL-STRINF · PL-MNUDTL). `store_models.dart` 서버 응답과 호출, `hours_text.dart` 영업시간 · 휴무일 · 브레이크 문구, `option_pick.dart` 옵션 선택과 금액, `store_map_sheet.dart` 점포 지도 창(`showStoreMap` — 장바구니도 같은 창, 지도 칸은 웹뷰이고 테스트는 `storeMapView` 를 바꿔 끼운다). 모양은 디자인 가이드다(사진 · 점포 머리 · 고정 칩 줄, 메뉴 줄은 `PriceTile`, 메뉴 상세는 수량 버튼(`CountStepper.filled` · `CountStepper.small`)만 가이드 모양이고 나머지는 앞 모양).
* `lib/cart/` - 장바구니(F-CRTEDT · S-MDCART). `cart_state.dart` 의 `cart` 가 머리줄 숫자 · 점포 메인 [장바구니 보기] · 장바구니 화면이 함께 보는 값이다. 비회원은 기기(`shared_preferences`, 마지막으로 바꾼 지 7일 지나면 삭제)에, 회원은 서버(`/pickup/me/cart`)에 넣고, 비회원 장바구니도 열 때 `/pickup/cart/check` 로 정리한 줄을 받아 다시 저장한다. 로그인하면 기기 장바구니를 `PUT /pickup/me/cart` 로 옮기고 성공한 뒤에만 기기에서 삭제한다(서버가 거절한 것이 확실할 때 — 400 이나 오류 코드가 붙은 4xx — 만 버리고, 그 밖의 실패는 유지하고 장바구니를 열거나 담을 때 다시 옮긴다). 장바구니 점포 줄의 거리 · 도보 시간은 홈과 같은 기준 위치(`homeLocation`)로 잰다. 로그아웃하면 빈 장바구니로 시작한다. 열기 · 담기 · 고치기 · 회원 바뀜은 한 줄로 차례차례 처리하고, 줄은 순서가 아니라 줄 자체(회원은 줄 번호, 비회원은 메뉴 · 옵션)로 가른다. 서버가 열며 정리한 알림은 장바구니를 열 때 한 번에 보이고, 담을 때의 알림은 토스트, 로그인 때 옮기며 받은 알림은 알림창이다. `cart_screen.dart` 장바구니 화면, `option_change_screen.dart` 옵션변경 풀팝업(옵션 줄은 메뉴 상세와 같은 `lib/store/option_view.dart`). `order_api.dart` 결제 전 확인(`POST /pickup/me/orders/check`, 걸린 까닭을 명세 문구 · 줄 표시로 바꿈)과 최근 요청사항. 장바구니 화면은 예상 픽업시간(여섯 칸 중 점포 도착 최소 시간 이상 — 값은 확인 응답에서 받는다) · 요청사항 시트(`lib/widgets/note_sheet.dart`) · 결제수단(`PayMethod`, `pay_box.dart`)을 선택하고 [결제하기]로 확인 · 취소 제한 동의까지 한다. [동의하고 결제]가 주문을 만들고(`payment_api.dart`) 결제 화면(`payment_screen.dart`, 결제창 → 결과 2초씩 1분 → 주문완료 `order_done_screen.dart` · 결제 실패 · 결과를 모름)을 연다. 결제창은 `payment_window.dart` 의 웹뷰가 `INIPayPro.pay(form)` 으로 열고, 카드사 · 간편결제 앱 주소는 앱 밖으로 넘긴다(Android 는 `MainActivity` 의 `payapp` 채널). 시험은 `paymentWindow` 를 가짜로 바꿔 끼운다(`docs/plans/2026-12-30-장바구니.md`).
* `lib/home/` - 홈 점포 목록 · 위치 설정 바텀시트 · 주소검색 풀팝업(F-STRLST · F-LOCSET). `home_models.dart` 거리 · 도보 시간 · 동 단위 주소 · 5km 거르기 · 정렬(홈 · 검색 · 즐겨찾기 모두 `openFirst` 로 영업중 점포가 먼저)과 서버 호출, `location.dart` 기기 위치(Android 11 이하는 `MainActivity` 위치 채널로 GPS · NETWORK 동시 요청)와 기기 저장값(동의 · 약관 버전 · 확인자료 · 일시 중지 · 마지막 주소), `location_consent.dart` 위치 동의(회원은 회원 정보, 비회원은 기기)와 로그인할 때 이어받기, `location_sheet.dart` 동의 → 권한 안내 → OS 권한 흐름(약관 · 권한 안내 시트의 버튼과, 정렬 시트의 [가까운 순]에서 열린 위치 설정 시트 전체는 앞에서 누른 자리와 같아 `LocationSheet.answerWait` 뒤에 받는다), `home_location.dart` 홈 · 검색 · 즐겨찾기가 함께 쓰는 기준 위치(처음 읽는 동안 마지막 주소로, 없으면 기준 위치 없는 목록으로 먼저 보임), `list_parts.dart` 홈 · 검색 · 즐겨찾기가 함께 쓰는 점포 카드(`StoreCardTile`) · 사진 · 점포 열기 · 검색어 강조 · 삭제한 뒤 잠깐 다음 삭제를 받지 않는 `DeleteHold` · 세로로 끌 때만 키보드를 내리는 `hideKeyboardOnDrag`(묶음 · 검색칸 · 필터 줄 · 정렬 시트는 디자인 가이드 조각 `lib/widgets/store_list.dart`). 카드(사진 · 주소)는 `storeCards` 가 함께 받고 4분이 지나면 다시 받는다(홈 · 검색 · 즐겨찾기 모두 앱으로 돌아올 때 확인).
* `lib/search/` - 점포 · 메뉴 검색(F-STRSCH). 최근 검색어는 기기에만 저장하고, 로그아웃 · 탈퇴 · 다른 회원 로그인 때 지운다(`MemberSession` 이 부름).
* `lib/favorites/` - 즐겨찾기 목록(찜 탭, S-FVLIST)과 찜 여부 · 찜 수(`favorite_state.dart`, PL-FAVSTR). 점포 메인 · 즐겨찾기 · 홈 · 검색이 같은 값을 보인다.
* `lib/navigation/` - 화면 이동 · 뒤로가기 공통 코드(명세 보관소 PL-NAVBCK). `screens.dart` 화면 목록(NAV-15, 화면 종류는 탭 첫 화면 · 하위 화면 · 풀팝업 · 흐름 끝), `app_nav.dart` 이동(push · replace · reset) · 뒤로가기 · 레이어 팝업(`popup`, 확인창 `confirm` · `alert` 도 이 모양) · 바텀시트 · 토스트 · 화면 · 시트 · 팝업이 열리거나 닫히는 동안 누른 것을 받지 않는 `gate` · `gated`(최대 `settle` 300ms, 「동작 줄이기」면 300ms, 그동안 시스템 뒤로도 `BackScope` 가 받지 않는다), `screen_frame.dart` 공통 머리줄(`TopNav` 를 쓴다. 데이터 화면명 · 사진 위 머리줄 · 아래 버튼 안전 영역). 화면 코드는 이것만 쓰고 `Navigator` · `PopScope` · `Scaffold` 를 직접 쓰지 않는다(`.github/scripts/back-navigation-check.mjs` 가 PR 에서 확인).
* `lib/home_shell.dart` - 아래 탭 넷(홈 · 찜 · 주문내역 · 마이페이지). 비회원은 홈만 열리고 다른 탭을 누르면 로그인 화면이 열린다.
* `lib/member/` - 회원 화면(로그인 · 가입 · 찾기 · 마이페이지 · 탈퇴 등). 서버 호출은 `HttpMemberApi`(whale-erp-api `/pickup/auth` · `/pickup/me` · `/pickup/terms`)이고 주소는 `--dart-define=PICKUP_API_URL=…` 로 준다. 주소가 없으면 로컬 확인용 `DemoMemberApi` 로 실행한다.
* `lib/api/api_client.dart` - whale-erp-api `/pickup/*` 호출부. 서버 주소 `PICKUP_API_URL`, 실패는 `ApiException`(상태 · 문구 · 서버 오류 코드 `code` · 본문), 로그인했으면 모든 요청에 액세스 토큰을 싣고(`HttpMemberApi.accessToken`), 401 이면 한 번 갱신해 다시 부른다. 5xx 문구는 고객에게 보이지 않고, 주소 검색 · 좌표 찾기만 서버가 503 에 실어 보낸 문구를 보인다(`show503`).
* `lib/widgets/` - 색 · 글자 · 간격 테마(`app_theme.dart`, 글꼴은 Pretendard 1.3.9 — `assets/fonts/`), 버튼, 사진(`photo.dart`), 배지, 수량 버튼, 금액 · 전화번호 표기(`format.dart`), 로고(`pickup_logo.dart`, 밝은색 · 진한색 · 가로, 그림은 `assets/images/` 이고 가로 로고는 `svg_path.dart` 로 벡터 경로를 그린다). Figma 기본 컴포넌트는 입력칸(`input_box.dart`) · 입력칸 이름과 안내 문구(`input_text.dart`) · 흰 묶음 카드(`white_card.dart`, 안쪽 여백은 `padding` 으로 바꾼다) · 체크박스와 토글과 라디오(`select_options.dart`) · 탭(`segment_tab.dart`) · 머리줄(`top_nav.dart`) · 하단 메뉴(`bottom_nav.dart`) · Footer(`app_footer.dart`) · 카드(`product_tiles.dart`) · 레이어 팝업(`layer_popup.dart`) · 바텀시트 틀(`layer_sheet.dart`) · 작은 버튼(`small_button.dart`) · 결과 없음 안내(`empty_view.dart`) · 선택 칸(`select_box.dart` · `choice_box.dart`) · 결제수단과 금액 버튼(`pay_box.dart`) · 떠 있다가 제자리에서 멈추는 버튼(`dock_scroll.dart`) · 주문 진행 단계(`order_steps.dart`) · 상품과 주문 상태 뱃지(`badges.dart`) · 새로고침 버튼(`refresh_button.dart`) · 회원 카드(`member_card.dart`) · 메뉴 한 줄(`menu_row.dart`) · 홈 · 검색 · 찜 · 주소검색의 묶음 · 검색칸 · 필터 줄 · 정렬 시트 · 결과 없음 · 가로로 넘기는 카드 · 주소 줄 · 점포의 [매장정보] · [찜] 버튼(`InfoButton`) · 아래 고정 버튼 줄(`BottomBar`)(`store_list.dart`)이다. `ScreenFrame` 의 아래 칸은 `SafeArea` 로 감싸지 않으니 그 칸의 위젯(`BottomNav` · `BottomBar`)이 홈 표시줄을 직접 피한다. 켜고 끄는 버튼은 `Tappable(toggled:)` 로 낭독기에 켜짐 · 꺼짐을 알린다. 실제 화면에는 머리줄(`ScreenFrame` 안)부터 단계별로 옮긴다(`docs/plans/2026-12-29-디자인-가이드-적용.md`). 한글 줄을 단어 단위로 바꾸는 글은 `KeepWordsText`(`keep_words.dart`), 애니메이션 시간과 곡선은 `motion.dart`, 아이콘은 `app_icon.dart`(`assets/icons/`)에 모은다.
* `lib/design/` - 공통 규칙을 모은 디자인 가이드 화면(`screens/guide_screen.dart`)과 Figma 시안을 옮긴 참고용 화면(스플래시 · 컴포넌트 · 로그인 · 회원가입 · 회원가입 완료 · 아이디와 비밀번호 찾기 · 홈과 바텀시트 · 주소검색 · 검색하기 · 즐겨찾기 · 매장 · 매장정보 · 메뉴상세 · 장바구니와 바텀시트 · 결제 실패 · 주문 완료 · 주문내역 · 주문상세 · 전자영수증 · 마이페이지 · 내정보 수정과 비밀번호 바텀시트 · 회원탈퇴 · 환경설정 · 이용약관). 본체는 `design_app.dart`, 고객 앱과 오가는 개발용 버튼은 `design_switch.dart` 다. 배포용과 profile 빌드에는 들어가지 않고, 실제 화면에 옮긴 뒤 함께 삭제한다.
* `docs/화면-추가.md` - 화면을 얹는 방법.
* `android/` · `ios/` - 플랫폼 설정. 번들 ID `kr.co.whaleerp.pickup` · 앱 이름 「웨일ERP 픽업」은 임시값이다.
* 서버는 whale-erp-api 의 `/pickup/*` 모듈이다.
* `docs/progress.md` - 계획 대비 진행 현황. 앱 코드를 바꾸는 커밋마다 갱신한다(`.githooks/pre-commit`).
* `DESIGN.md` - 제목 · 절 이름만 있는 빈 틀. 디자인 기준은 명세 보관소 DC-PKSAMP(픽업 앱 디자인 샘플 비교)이고, 기준 샘플(쟁점 PKS-1)이 정해지면 그 값을 옮긴다. `PRODUCT.md` - 명세 보관소 PRD · DC-PKTECH · DC-PKJRNY 에서 옮긴 제품 사실.
