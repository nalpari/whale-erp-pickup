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
  - { id: design-md, resource: ../DESIGN.md, title: Design system }
generated: { by: claude-code/opus-5.5, at: 2026-12-24T05:40:00Z }
---

# Stack

| Piece         | Version | Notes                                              |
|---------------|---------|----------------------------------------------------|
| Flutter       | stable  | Android · iOS 만. 웹 · 데스크톱 타깃 없음.          |
| Dart SDK      | ^3.13.7 | `pubspec.yaml` `environment.sdk`.                   |
| flutter_lints | ^6.0.0  | `analysis_options.yaml`(build · android · ios 제외). |
| http          | ^1.6.0  | 서버 호출부(`lib/api/api_client.dart`).              |
| url_launcher  | ^6.3.3  | 점포 정보의 지도보기 · 매장전화 · SNS 를 앱 밖으로 연다. |

직원 근무 앱(`whale-erp-staff-mobile-app`)과 같은 기본 설정(최소 OS · 휴대전화 전용 · 세로 고정 · 출시 서명)이다.

# Layout

* `lib/main.dart` - 앱 진입점. `AppScreen` 마다 화면을 만드는 `_build` 가 있다.
* `lib/store/` - 점포 메인 · 점포 정보 · 메뉴 상세(PL-STRMAI · PL-STRINF · PL-MNUDTL). `store_models.dart` 서버 응답과 호출, `hours_text.dart` 영업시간 · 휴무일 · 브레이크 문구, `option_pick.dart` 옵션 선택과 금액. 모양은 임시값이다.
* `lib/navigation/` - 화면 이동 · 뒤로가기 공통 코드(명세 보관소 PL-NAVBCK). `screens.dart` 화면 목록(NAV-15), `app_nav.dart` 이동(push · replace · reset) · 뒤로가기 · 확인창 · 바텀시트 · 토스트, `screen_frame.dart` 공통 머리줄(데이터 화면명 · 사진 위 머리줄 · 아래 버튼 안전 영역). 화면 코드는 이것만 쓰고 `Navigator` · `PopScope` · `Scaffold` 를 직접 쓰지 않는다(`.github/scripts/back-navigation-check.mjs` 가 PR 에서 확인).
* `lib/home_shell.dart` - 아래 탭 넷(홈 · 찜 · 주문내역 · 마이페이지). 비회원은 홈만 열린다. 고객 인증 전에는 가상 고객 번호가 있으면 회원이다.
* `lib/api/api_client.dart` - whale-erp-api `/pickup/*` 호출부. 서버 주소 `PICKUP_API_URL`, 개발 빌드의 가상 고객 번호 `PICKUP_DEV_CUSTOMER`(헤더 `x-pickup-dev-customer`).
* `lib/widgets/` - 색 · 글자 · 간격 테마(`app_theme.dart`), 버튼, 사진(`photo.dart`), 배지, 수량 버튼, 금액 · 전화번호 표기(`format.dart`).
* `docs/화면-추가.md` - 화면을 얹는 방법.
* `android/` · `ios/` - 플랫폼 설정. 번들 ID `kr.co.whaleerp.pickup` · 앱 이름 「웨일ERP 픽업」은 임시값이다.
* 서버는 whale-erp-api 의 `/pickup/*` 모듈이다.
* `docs/progress.md` - 계획 대비 진행 현황. 앱 코드를 바꾸는 커밋마다 갱신한다(`.githooks/pre-commit`).
* `DESIGN.md` - 제목 · 절 이름만 있는 빈 틀. 디자인 기준은 명세 보관소 DC-PKSAMP(픽업 앱 디자인 샘플 비교)이고, 기준 샘플(쟁점 PKS-1)이 정해지면 그 값을 옮긴다. `PRODUCT.md` - 명세 보관소 PRD · DC-PKTECH · DC-PKJRNY 에서 옮긴 제품 사실.
