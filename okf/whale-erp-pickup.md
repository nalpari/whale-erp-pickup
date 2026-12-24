---
type: Application
title: Whale ERP Pickup
description: Flutter 픽업오더 고객 앱(Whale ERP, Android · iOS). 앱 전용, 화면은 모두 Flutter.
resource: https://github.com/nalpari/whale-erp-pickup
tags: [erp, pickup, flutter]
sources:
  - { id: pubspec, resource: ../pubspec.yaml, title: Dependency manifest }
  - { id: lib-dir, resource: ../lib, title: App entry }
  - { id: design-md, resource: ../DESIGN.md, title: Design system }
generated: { by: claude-code/opus-5.6, at: 2026-12-24T05:10:00Z }
---

# Stack

| Piece         | Version | Notes                                              |
|---------------|---------|----------------------------------------------------|
| Flutter       | stable  | Android · iOS 만. 웹 · 데스크톱 타깃 없음.          |
| Dart SDK      | ^3.13.7 | `pubspec.yaml` `environment.sdk`.                   |
| http          | ^1.6.0  | 서버 호출.                                         |
| flutter_secure_storage | ^11.2.0 | 로그인 토큰 저장(Keychain · Keystore). Android 자동 백업은 끈다. iOS 는 앱을 삭제해도 Keychain 이 유지되어 설치 뒤 첫 실행에서 삭제한다(`ios/Runner/AppDelegate.swift`). |
| geolocator_android · geolocator_apple · geolocator_platform_interface | ^5.0.2 · ^2.3.13 · ^4.2.6 | 기기 위치 권한 확인 · 요청. 묶음 패키지 `geolocator` 는 Windows 부품이 `flutter_secure_storage` 와 충돌해 쓰는 플랫폼만 넣었다. |
| flutter_lints | ^6.0.0  | `analysis_options.yaml`(build · android · ios 제외). |

직원 근무 앱(`whale-erp-staff-mobile-app`)과 같은 기본 설정(최소 OS · 휴대전화 전용 · 세로 고정 · 출시 서명)이다.

# Layout

* `lib/main.dart` - 앱 진입점. 화면 목록의 화면마다 만들 위젯을 연결한다.
* `lib/navigation/` - 화면 목록 · 공통 뒤로가기 · 공통 머리줄(PL-NAVBCK). 화면 코드는 Navigator 를 직접 쓰지 않는다.
* `lib/member/` - 회원 화면(로그인 · 가입 · 찾기 · 마이페이지 · 탈퇴 등). 서버 호출은 `HttpMemberApi`(whale-erp-api `/pickup/auth` · `/pickup/me` · `/pickup/terms`)이고 주소는 `--dart-define=PICKUP_API_URL=…` 로 준다. 주소가 없으면 로컬 확인용 `DemoMemberApi` 로 실행한다.
* `lib/widgets/` - 색 · 글자 값과 버튼 · 입력 칸.
* `android/` · `ios/` - 플랫폼 설정. 번들 ID `kr.co.whaleerp.pickup` · 앱 이름 「웨일ERP 픽업」은 임시값이다.
* 서버는 whale-erp-api 의 `/pickup/*` 모듈이다.
* `docs/progress.md` - 계획 대비 진행 현황. 앱 코드를 바꾸는 커밋마다 갱신한다(`.githooks/pre-commit`).
* `DESIGN.md` - 제목 · 절 이름만 있는 빈 틀. 디자인 기준은 명세 보관소 DC-PKSAMP(픽업 앱 디자인 샘플 비교)이고, 기준 샘플(쟁점 PKS-1)이 정해지면 그 값을 옮긴다. `PRODUCT.md` - 명세 보관소 PRD · DC-PKTECH · DC-PKJRNY 에서 옮긴 제품 사실.
