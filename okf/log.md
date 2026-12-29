# Bundle history

## 2026-12-29
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 마지막 주소가 없으면 처음 현재 위치를 읽는 동안 기준 위치 없는 목록을 먼저 보인다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — Android 11 이하 현재 위치를 GPS 와 NETWORK 에 함께 청한다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 처음 현재 위치를 읽는 동안 마지막 주소 기준 목록을 먼저 보인다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 찜을 로그인 회원에 연결했다. `ApiClient` 가 가상 고객 번호(`PICKUP_DEV_CUSTOMER`) 대신 로그인 토큰을 싣는다.
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 검색 화면도 앱으로 돌아올 때 오래된 카드를 다시 받는다. 자동 리뷰 지적 9건을 고쳤다(주소검색 · 홈 목록 · 점포 메인 · 메뉴 상세 · 찜 탭 · 사진 로그).
* **Update**: [Whale ERP Pickup](/whale-erp-pickup.md) — 주소 검색 · 좌표 찾기의 503 서버 문구를 보이게 했다(`ApiClient.post` 의 `show503`).

## 2026-12-24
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
