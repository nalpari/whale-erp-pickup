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
| PR 규칙 검사 | `.github/workflows/pr-rules.yml` 「문구 규칙」(`.dart` 포함) | ✅ 「뒤로가기 규칙」은 웹 기준이라 삭제했다. 첫 화면을 만들 때 Dart 용으로 다시 만든다(`docs/plans/2026-12-22-화면-이동-뒤로가기.md`) |
| 커밋 훅 | `.githooks/pre-commit`(앱 코드 커밋에 이 문서 갱신 강제) | ✅ 클론마다 `git config core.hooksPath .githooks` |
| 아이콘 · 스플래시 | Flutter 기본 | ❌ 시안이 나오면 넣는다 |
| 화면 이동 · 뒤로가기 | `lib/navigation/`(화면 목록 · 공통 함수 · 공통 머리줄), `test/navigation_rule_test.dart` | 🟡 회원 화면까지 적용. PR 자동 검사는 아직 없다 |
| 회원 화면 | `lib/member/` — 로그인 · 회원가입 · 아이디 / 비밀번호 찾기 · 마이페이지 · 내정보 수정 · 환경설정 · 약관 및 정책 · 회원탈퇴(ERPPICKUP-24 · 25 · 26 · 31 · 32 · 33 · 34) | 🟡 서버(`/pickup/auth` · `/pickup/me` · `/pickup/terms`)에 연결. 로그인 토큰은 기기 보안 저장소에 저장. 약관은 예시 문안, 실제 기기 확인 전 |

## 2. 다음에 할 일

1. 번들 ID · 앱 이름 확정 (외부 등록 전)
2. Dart 용 뒤로가기 PR 검사(`docs/plans/2026-12-22-화면-이동-뒤로가기.md` 6)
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
- 2026-12-23 · 8ea2008 · 회원 화면(로그인부터 탈퇴까지)과 공통 화면 이동 · 머리줄 · 아래 탭을 추가. 모양은 Figma 「픽업오더 2026_Fin_Ver2.0」, 동작 · 문구는 명세 보관소 기준. 서버 호출은 로컬 확인용 구현
- 2026-12-24 · 8ea2008 · 회원 화면을 whale-erp-api 의 고객 회원 경로에 연결(`HttpMemberApi`, 주소는 `PICKUP_API_URL`). 액세스 토큰 갱신 · 접속 종료 · 연결 실패 안내, 로그인 토큰의 기기 보안 저장소(`flutter_secure_storage`) 저장을 추가
- 2026-12-24 · 6941adc · iOS 에서 앱을 삭제하고 다시 설치하면 앞 회원으로 로그인되던 문제를 고침(설치 뒤 첫 실행에서 Keychain 의 로그인 삭제). 시뮬레이터에서 확인
- 2026-12-24 · 319d44e · 회원가입에 휴대폰 인증번호 단계를 추가. 문자 발송을 붙이기 전이라 임시 번호 1234 를 화면에 표시하고 앱에서만 확인한다. 배포 전에 문자 발송 API 와 서버 확인으로 바꿔야 한다
- 2026-12-24 · 319d44e · 로그인하지 않아도 홈으로 시작하게 바꾸고, 환경설정에 기기 위치 권한 안내와 권한 켜기를 추가. 비회원은 로그인 화면 아래에서 약관 및 정책을 본다. 첫 실행의 권한 안내 화면(F-FSTRUN)은 아직 없다
