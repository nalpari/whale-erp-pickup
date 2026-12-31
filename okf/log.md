# Bundle history

## 2026-12-31
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 화면 문구 맞추기(오너 결정): 홈 정렬 「가까운 순」, 로그아웃 · 비밀번호 재설정 문구 붙여 쓰기, 빈 화면 문구 마침표 없음, 여러 메뉴 요약 「외 N건」. 앱 · 디자인 가이드 · 계획 문서 · 주석을 맞췄다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 최근 검색어를 로그아웃 · 탈퇴 · 다른 회원 로그인 때 지우는 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 장바구니 3단계(주문 만들기 · 결제 화면 · 결제창 웹뷰 · 주문완료)와 `webview_flutter` 를 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 장바구니 옮기기 실패 처리와 점포 거리 · 도보 시간을 Layout 에 반영했다.

## 2026-12-30
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 장바구니 2단계(픽업시간 · 요청사항 · 결제수단 · 결제 전 확인)와 `note_sheet.dart` · `PayMethod` 를 옮긴 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 점포 지도 창(`store_map_sheet.dart`)과 의존성 `webview_flutter` 를 Dependencies · Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 장바구니(`lib/cart/`)와 `ApiException.code` 를 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 홈 · 즐겨찾기가 다시 받은 목록의 카드를 먼저 받은 뒤 바꾸게 했다. 구조가 그대로라 본문은 바꾸지 않았다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 홈 · 검색 · 즐겨찾기 정렬이 `openFirst` 로 영업중 점포를 먼저 보이는 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 참고용 위치 설정 시트의 [수정] 버튼을 삭제했다. 구조가 그대로라 본문은 바꾸지 않았다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 홈 가로 로고(`PickupLogo.row`)를 벡터 경로로 그리게 되고 경로 읽기(`svg_path.dart`)를 나눈 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 참고용 장바구니의 픽업시간 안내를 없애고 저장하는 주소를 1개로 바꿨다. 구조가 그대로라 본문은 바꾸지 않았다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 메뉴 상세는 수량 버튼만 가이드 모양인 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 누르기를 막는 시간이 최대 300ms 인 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 화면이 움직이는 동안 시스템 뒤로도 받지 않는 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 점포 메인 · 점포 정보 · 메뉴 상세가 디자인 가이드 모양이 된 것과, 화면이 움직이는 동안 누른 것을 받지 않는 `appNav.gate` 를 Layout 에 반영했다.

## 2026-12-29
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 위치 설정 시트 전체가 잠시 뒤에 눌리는 것, 삭제 뒤 잠깐 멈춤 · 세로로 끌 때만 키보드 내리기를 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 검색 · 찜이 디자인 가이드 조각(`store_list.dart`)을 쓰고 `list_parts.dart` 가 점포 카드만 갖게 된 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 위치 약관 · 권한 안내 시트 버튼이 잠시 뒤에 눌리는 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 확인창(`confirm` · `alert`)이 레이어 팝업 모양을 쓰게 된 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 홈 · 주소검색이 디자인 가이드 조각(`store_list.dart`)을 쓰게 된 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 실제 화면의 공통 머리줄이 `TopNav` 를 쓰게 된 것을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 디자인 가이드 브랜치에 main(회원 화면 · 위치 읽기)을 합쳤다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 디자인 가이드 화면을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 이용약관 참고용 화면을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 환경설정 참고용 화면을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 회원탈퇴 참고용 화면을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 내정보 수정 화면과 비밀번호 바텀시트를 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 마이페이지의 머리줄 선, 주문내역의 빈 화면, 홈 · 주문 완료 · 주문내역의 상품 요약을 바꿨다. 구조가 그대로라 본문은 바꾸지 않았다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 마이페이지 참고용 화면과 회원 카드(`member_card.dart`) · 메뉴 한 줄(`menu_row.dart`)을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 전자영수증 참고용 화면을 Layout 에 반영했다. 하단 메뉴의 아이콘 효과를 없앤 것은 구조가 그대로라 본문은 바꾸지 않았다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 고객 앱의 개발용 「디자인」 버튼(`design_switch.dart`)과 가이드 본체(`design_app.dart`)를 Layout 에 반영하고, 삭제한 `lib/main_design.dart` 를 제외했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 컴포넌트 화면의 「뱃지」 묶음과 주문 상태 · 준비중 · 개수 뱃지(`badges.dart`)를 Layout 에 반영했다.

## 2026-12-28
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 주문내역 · 주문상세 참고용 화면, 주문내역 카드와 새로고침 버튼(`refresh_button.dart`)을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 결제 실패 · 주문 완료 참고용 화면과 진행 단계 위젯(`order_steps.dart`)을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 장바구니의 지도 · 옵션변경 · 요청사항 바텀시트와 금액 버튼을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 떠 있다가 제자리에서 멈추는 버튼(`dock_scroll.dart`)을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 장바구니 참고용 화면과 선택 칸 · 결제수단 위젯을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 매장정보 · 메뉴상세 참고용 화면을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 참고용 화면의 상품 뱃지 글자 굵기를 통일했다. 구조는 그대로라 본문은 바꾸지 않았다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 매장 참고용 화면의 준비중 띠 문구와 상품 뱃지 너비를 맞췄다. 구조는 그대로라 본문은 바꾸지 않았다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 매장 참고용 화면을 Layout 에 반영했다. 하단 메뉴 전환 애니메이션과 메뉴 카드의 뱃지 · 일시품절은 구조가 그대로라 본문은 바꾸지 않았다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 참고용 화면의 필터 세 칸 너비, 하단 메뉴 아래 여백, 「준비중」 굵기를 맞췄다. 구조는 그대로라 본문은 바꾸지 않았다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 주소검색 · 검색하기 · 즐겨찾기 참고용 화면을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 바텀시트와 점포 카드의 간격을 시안에 맞췄다. 구조는 그대로라 본문은 바꾸지 않았다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 홈과 바텀시트 참고용 화면, 가로 로고(`PickupLogo.row`)를 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 바텀시트 틀(`layer_sheet.dart`, `appNav.layerSheet`)과 작은 버튼(`small_button.dart`)을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 단어 단위 줄바꿈 글 위젯(`keep_words.dart`)을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 레이어 팝업(`layer_popup.dart`, `appNav.popup`)과 결과 없음 안내(`empty_view.dart`)를 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 아이디 · 비밀번호 찾기 참고용 화면을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 회원가입 완료 참고용 화면과 `WhiteCard` 의 여백 값을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 입력칸 이름 · 안내 문구(`input_text.dart`)와 흰 묶음 카드(`white_card.dart`)를 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 진한색 로고(`PickupLogo.dark`)를 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — Figma 기본 컴포넌트 위젯과 애니메이션 값(`lib/widgets/motion.dart`), 아이콘(`assets/icons/`)을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 디자인 가이드(`lib/main_design.dart` · `lib/design/`)와 로고 위젯 · 그림(`assets/images/`)을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 앱 글꼴 Pretendard 1.3.9(`assets/fonts/`)를 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 마지막 주소가 없으면 처음 현재 위치를 읽는 동안 기준 위치 없는 목록을 먼저 보인다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — Android 11 이하 현재 위치를 GPS 와 NETWORK 에 함께 청한다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 처음 현재 위치를 읽는 동안 마지막 주소 기준 목록을 먼저 보인다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 찜을 로그인 회원에 연결했다. `ApiClient` 가 가상 고객 번호(`PICKUP_DEV_CUSTOMER`) 대신 로그인 토큰을 싣는다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 검색 화면도 앱으로 돌아올 때 오래된 카드를 다시 받는다. 자동 리뷰 지적 9건을 고쳤다(주소검색 · 홈 목록 · 점포 메인 · 메뉴 상세 · 찜 탭 · 사진 로그).
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 주소 검색 · 좌표 찾기의 503 서버 문구를 보이게 했다(`ApiClient.post` 의 `show503`).

## 2026-12-24
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 위치 동의를 회원은 회원 정보 기준으로 맞춘 `lib/home/location_consent.dart` 추가.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 회원 화면 브랜치에 홈 · 점포 화면을 합쳤다. 위치 권한은 `lib/home/location.dart` 하나로 확인한다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — iOS 에서 앱을 다시 설치하면 첫 실행에서 앞 로그인을 삭제한다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 회원 화면을 서버(`HttpMemberApi`)에 연결하고 `http` 를 추가했다. 약관 본문은 서버에서 받는다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 검색(`lib/search/`) · 즐겨찾기(`lib/favorites/`), 함께 쓰는 기준 위치 · 카드 · 목록 조각을 Layout 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 홈 · 위치 설정 · 주소검색(`lib/home/`), 풀팝업 화면 종류, `geolocator` · `shared_preferences` 를 Layout · Stack · sources 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 점포 화면 셋(`lib/store/`)과 `url_launcher` 를 Layout · Stack · sources 에 반영했다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 화면 이동 · 뒤로가기 공통 코드(`lib/navigation/`), 아래 탭, 서버 호출부(`lib/api/`), 테마를 Layout · Stack 에 반영했다.

## 2026-12-23
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 회원 화면과 공통 화면 이동을 추가해 Layout 을 고쳤다. 약관 화면은 법무 검토 전 예시 문안(`lib/member/terms_draft.dart`)을 표시한다.

## 2026-12-22
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — Next.js 모바일 웹을 Flutter 네이티브 앱으로 바꿨다. sources 를 package.json · src/app 에서 pubspec.yaml · lib 로 바꾸고 Stack · Layout 을 고쳤다.

## 2026-12-15
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 디자인 기준을 없는 문서 DC-PKTONE 에서 DC-PKSAMP(픽업 앱 디자인 샘플 비교)로 고쳤다. 기준 샘플(PKS-1)은 미정.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — PRODUCT.md 를 명세 보관소 PRD · DC-PKTECH · DC-PKJRNY 에 적힌 사실로 채웠다(Platform · Users · Purpose · Positioning · Operating Context · Constraints).
* **Create**: [Whale ERP Pickup](/whale-erp-pickup.md) — 초기 설정. 직원 근무 앱 저장소와 같은 Next.js 16.3.3 · React 19.2.8 · pnpm 11.18.0 뼈대와 기본 페이지 하나.
