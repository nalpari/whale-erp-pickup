# 진행 현황 — 계획 대비 분석

계획: 명세 보관소 「WHALE ERP PICKUP」. 화면 퍼블리싱: `nalpari/whale-erp-pickup-app-pub`.

상태: ✅ 완료 · 🟡 일부 · ❌ 안 함 · ⏸ 보류

## 1. 기본 설정 (직원 앱 `whale-erp-staff-mobile-app`과 같은 틀)

| 항목 | 지금 값 | 상태 · 할 일 |
| --- | --- | --- |
| 앱 형태 | Flutter 네이티브 앱. 앱 전용(웹 주문 없음), 화면을 모두 Flutter 로 만든다(명세 보관소 DC-PKTECH 「앱 형태」) | ✅ 저장소는 `whale-erp-pickup` 하나. 결제창 방식은 계약 PG 가 정해진 뒤(DC-PKTECH 7절) |
| 번들 ID / 패키지명 | `kr.co.whaleerp.pickup` (로컬에서만 사용, 임시) | ⏸ Apple · Firebase · Play 에 등록하기 전에 확정한다 |
| 앱 이름 | 「웨일ERP 픽업」 (임시) | ⏸ 확정 필요 |
| 기기 범위 | 휴대전화 전용(`TARGETED_DEVICE_FAMILY = "1"`) · 세로 고정 | ✅ 직원 앱과 같다 |
| 최소 OS | iOS 15.4 이상 · Android 7(API 24) 이상(`minSdk = 24` 못박음) | 🟡 직원 앱과 같다. 계약 PG 결제 모듈 · 쓰는 플러그인의 최소 OS 와 맞는지 다시 본다 |
| 릴리즈 서명 | `android/key.properties`가 있으면 그 키, 없으면 debug 키 + 경고(`warnDebugSignedRelease`) | 🟡 실제 업로드 키와 보관자는 정하지 않았다. iOS 서명은 회사 Apple 계정이 생긴 뒤 |
| 정적 분석 | `flutter_lints` + `analysis_options.yaml`(build · android · ios 제외) | ✅ |
| PR 리뷰 | `.github/workflows/pr-agent.yml`(pr-agent 한국어 리뷰 → Buzz) | 🟡 저장소 시크릿 `OPENROUTER_KEY` · `BUZZ_PRIVATE_KEY`가 있어야 돈다 |
| PR 규칙 검사 | `.github/workflows/pr-rules.yml` 「문구 규칙」(`.dart` 포함) · 「뒤로가기 규칙」(Dart, `back-navigation-check.mjs`) | ✅ |
| 커밋 훅 | `.githooks/pre-commit`(앱 코드 커밋에 이 문서 갱신 강제) | ✅ 클론마다 `git config core.hooksPath .githooks` |
| 아이콘 · 스플래시 | Flutter 기본 | ❌ 시안이 나오면 넣는다 |
| 화면 이동 · 뒤로가기 | `lib/navigation/` — 화면 목록 · 공통 뒤로가기 · 공통 머리줄 · 위에 뜬 것부터 닫기 · 입력 중 이탈 · 결제 대기 막기(PL-NAVBCK) | 🟡 풀팝업 · 비회원 탭 → 로그인 · 푸시 주소 함수는 해당 화면을 만들 때(`docs/plans/2026-12-22-화면-이동-뒤로가기.md`) |
| 아래 탭 · 테마 | `lib/home_shell.dart` 홈 · 찜 · 주문내역 · 마이페이지, `lib/widgets/app_theme.dart` | 🟡 색 · 크기는 디자인 캡처에서 옮겼다. 글꼴은 확인하지 못해 기기 기본 글꼴. 탭 내용은 「준비 중」 |
| 서버 호출부 | `lib/api/api_client.dart` — `PICKUP_API_URL`, 15초 제한, 오류 문구 변환, 개발 빌드의 가상 고객 번호(`PICKUP_DEV_CUSTOMER`) | ✅ 고객 인증이 생기면 가상 고객 번호 대신 로그인 토큰을 싣는다 |
| 점포 화면 | `lib/store/` — 점포 메인(사진 · 점포 머리 · 고정 탭 · [전체 카테고리] · 일시품절 · 준비중) · 점포 정보(빈 값 줄 숨김 · 지도보기 · 전화 · SNS) · 메뉴 상세(옵션 SET · 수량 · 금액 · 준비중 · 일시품절) | 🟡 모양은 임시값(디자인 가이드 뒤 맞춤). [찜] · [장바구니 담기]는 해당 일감에서 동작을 붙인다(`docs/plans/2026-12-24-점포-화면.md`) |

## 2. 다음에 할 일

1. 번들 ID · 앱 이름 확정 (외부 등록 전)
2. 디자인 가이드가 나오면 점포 화면 모양 맞추기 · 찜 · 장바구니
3. 저장소 시크릿(`OPENROUTER_KEY` · `BUZZ_PRIVATE_KEY`) 확인 — pr-agent 리뷰가 돌게
4. 아이콘 · 스플래시 시안
5. 결제창 방식 — 계약 PG 가 정해지면 정한다

## 3. 실기기에서 볼 것

직원 앱(웹뷰)에서 겪은 문제 가운데 네이티브 앱에도 해당하는 것만 옮겼다. 웹뷰 · 웹 전용 항목(확대 막기, 웹 시트 스크롤, View Transition, 브리지 준비 등)은 해당하지 않아 옮기지 않았다.

| 확인할 것 | 메모 |
| --- | --- |
| 노치 · 홈 바에 내용이 가림 | `SafeArea` 로 여백 확보 |
| 키보드가 하단 버튼을 가림 | 입력 화면마다 실기기 확인 |
| 첫 화면이 하얗게 번쩍임 | 첫 화면이 그려질 때까지 스플래시 유지 |
| 카카오톡에서 링크를 열면 앱이 안 뜸 | 카카오톡 인앱 브라우저는 앱 링크를 잘 열지 않는다. 주문 알림 링크에 해당 |
| 아이폰 개인 서명 앱이 7일 뒤 안 열림 | 회사 Apple 계정이 생기면 TestFlight |

## 분석 기록

커밋마다 한 줄씩 추가한다. 형식: `날짜 · 분석 시점 HEAD · 바뀐 점 요약`

- 2026-12-15 · (첫 커밋) · `flutter create`(org `kr.co.whaleerp`, Android · iOS)로 시작하고 직원 앱의 기본 설정(서명 · 최소 OS · 휴대전화 전용 · 세로 고정 · lint · .gitignore · pre-commit · pr-agent)을 옮김. 앱 코드는 빈 화면 하나
- 2026-12-22 · e6f18f2 · Flutter 프로젝트를 `whale-erp-pickup-app` 에서 이 저장소 루트로 옮기고 Next.js 코드 · 설정을 삭제. 앱 형태(Flutter 네이티브, 앱 전용)를 상태 표에 반영하고 웹 기준 뒤로가기 검사를 삭제. 앱 코드는 빈 화면 하나 그대로
- 2026-12-24 · 8ea2008 · 화면 이동 · 뒤로가기 공통 코드(화면 목록 · `appNav` · `ScreenFrame`), 아래 탭 넷, 색 테마, 서버 호출부, Dart 용 뒤로가기 검사를 추가. 공통 코드는 닫힌 PR #5 의 틀을 가져와 회원 화면 연결을 빼고 풀팝업 이전 단계 · 결제 대기 토스트 · 비우기(reset) · 탭 다시 누르기를 더함. 화면 추가 방법은 `docs/화면-추가.md`
- 2026-12-24 · 81f0505 · 리뷰 반영: 결제 대기 중 머리줄 ← · iOS 가장자리 밀기에도 토스트, 200 인데 JSON 이 아닌 응답은 실패로, 뒤로가기 검사가 `navigatorKey` · Cupertino 틀 · `showAdaptiveDialog` 도 잡음, 흐름 끝은 주문완료를 만들 때로 미룸, 쓰지 않는 색 · 글자 · 버튼 값 삭제
- 2026-12-24 · 35138d5 · 리뷰 반영: Android 출시용 빌드에 인터넷 권한, 결제 대기 중 머리줄 오른쪽 · 아래 버튼도 막음, 서버 호출 제한 시간을 전체 15초로, 5xx 는 서버 문구 대신 기본 문구
- 2026-12-24 · 09c6f21 · 점포 메인 · 점포 정보 · 메뉴 상세 화면과 서버 호출(`lib/store/`)을 추가. 공통 틀에 데이터 화면명 · 사진 위 머리줄 · 아래 버튼 안전 영역 · 바로 연 화면의 ← 에 같은 점포 번호 · 바텀시트 위 토스트 · 사진 크게 보기를 더함. 지도 · 전화 · SNS 를 여는 `url_launcher` 추가
- 2026-12-24 · 6d6ab61 · 리뷰 반영: 옵션 줄의 꺼진 −/+ 가 옵션 선택을 바꾸지 않게, 필수 라디오는 − 로 해제되지 않게, 점포 메인의 겹친 다시 읽기는 마지막 요청만 반영
