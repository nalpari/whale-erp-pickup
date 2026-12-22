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
generated: { by: claude-code/opus-5.5, at: 2026-12-22T06:25:18Z }
---

# Stack

| Piece         | Version | Notes                                              |
|---------------|---------|----------------------------------------------------|
| Flutter       | stable  | Android · iOS 만. 웹 · 데스크톱 타깃 없음.          |
| Dart SDK      | ^3.13.7 | `pubspec.yaml` `environment.sdk`.                   |
| flutter_lints | ^6.0.0  | `analysis_options.yaml`(build · android · ios 제외). |

직원 근무 앱(`whale-erp-staff-mobile-app`)과 같은 기본 설정(최소 OS · 휴대전화 전용 · 세로 고정 · 출시 서명)이다.

# Layout

* `lib/main.dart` - 앱 진입점. 지금은 빈 첫 화면 하나뿐이고 기능 화면은 없다.
* `android/` · `ios/` - 플랫폼 설정. 번들 ID `kr.co.whaleerp.pickup` · 앱 이름 「웨일ERP 픽업」은 임시값이다.
* 서버는 whale-erp-api 의 `/pickup/*` 모듈이다.
* `docs/progress.md` - 계획 대비 진행 현황. 앱 코드를 바꾸는 커밋마다 갱신한다(`.githooks/pre-commit`).
* `DESIGN.md` - 제목 · 절 이름만 있는 빈 틀. 디자인 기준은 명세 보관소 DC-PKSAMP(픽업 앱 디자인 샘플 비교)이고, 기준 샘플(쟁점 PKS-1)이 정해지면 그 값을 옮긴다. `PRODUCT.md` - 명세 보관소 PRD · DC-PKTECH · DC-PKJRNY 에서 옮긴 제품 사실.
