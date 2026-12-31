## 이 저장소

WHALE ERP 픽업오더 **고객 앱**(Flutter, Android · iOS)이다. 앱 전용이라 웹으로 주문하는 화면은 없고,
화면은 모두 Flutter 로 만든다(모바일 웹을 웹뷰로 감싸지 않는다). 예외는 점포 지도 창의 지도 칸 하나로, 서버의 카카오 지도 페이지를 웹뷰로 띄운다(`docs/plans/2026-12-30-점포-지도.md`). 서버는 whale-erp-api 의 `/pickup/*` 모듈이다.
요구사항 · 기능 · 명세 · 정책은 명세 보관소 whale-erp-pickup 프로젝트(PRD · 기술 구조 DC-PKTECH · 디자인 샘플 비교 DC-PKSAMP)가 기준이다.

## 기본 설정

- 번들 ID · 패키지 `kr.co.whaleerp.pickup` 과 앱 이름 「웨일ERP 픽업」은 **임시값이고 로컬에서만 쓴다**. 확정 전에는 Apple · Firebase · Play 에 등록하지 않는다(등록하면 바꾸기 어렵다).
- 휴대전화 전용(`TARGETED_DEVICE_FAMILY = "1"`), 세로 고정, iOS 15.4 이상, Android 7(API 24) 이상(`minSdk = 24` 못박음).
- 출시 서명: `android/key.properties`(커밋하지 않는다, 형식은 `android/key.properties.example`)가 있으면 그 키로 서명하고, 없으면 debug 키로 서명하며 `warnDebugSignedRelease` 가 경고한다.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release      # android/key.properties 가 있으면 그 키, 없으면 debug 키(경고)
flutter build ios --simulator    # Xcode · CocoaPods 필요
```

## 진행 현황 기록 (커밋마다)

`lib/` · `android/` · `ios/` · `assets/` · `pubspec.yaml` 을 바꾸는 커밋에는 `docs/progress.md` 갱신(상태 표, 「다음에 할 일」, 「분석 기록」 한 줄)을 함께 넣는다.
`.githooks/pre-commit` 이 이를 검사한다. 클론마다 한 번 켠다(먼저 쓰던 훅이 있는지 확인, `docs/README.md`).
이 검사만 건너뛸 때는 `SKIP_PROGRESS_CHECK=1 git commit ...` 을 쓰고 `--no-verify` 는 쓰지 않는다.

## 공통 규칙

- 용어는 WHALE ERP 공통 용어집(`whale-erp-v2/CLAUDE.md`)의 표준 표기만 쓴다. 없는 개념은 용어집에 먼저 넣는다.
- **main 에 바로 커밋 · 푸시하지 않는다.** 브랜치를 따서 PR 로 올리고 리뷰를 거쳐 머지한다.
- 코드를 고치기 전에 `docs/plans/` 의 관련 계획 문서를 먼저 확인하고 고친다.

## okf/

`okf/`는 이 저장소의 OKF v0.2 지식 번들이다. 코드를 수정했을 때, 그 파일이 어떤
concept의 `sources[].resource`에 들어 있으면 해당 concept 본문을 고치고
`generated.at`을 갱신한 뒤 `okf/log.md`에 한 줄 남긴다. 해당 없으면 건드리지 않는다.
Stop 훅(`.claude/hooks/okf-stale.sh`)이 이를 확인한다.

## 디자인

@DESIGN.md

화면을 만들거나 수정하기 전에 DESIGN.md 를 먼저 읽고 그 값과 컴포넌트를 쓴다. 디자인 규칙은 DESIGN.md 에만 적고 다른 문서는 그 파일을 가리킨다. PRODUCT.md 는 명세 보관소 PRD · DC-PKTECH · DC-PKJRNY 에 적힌 사실만 담는다.

## 문구

사람 · AI(Claude · Codex · Gemini · 서브 에이전트) 모두 문장을 만들 때 지킨다. 사용자가 보는 글 — 서비스 화면 · 오류 · 알림 문구, 데모 · 목업, 문서, PR 본문 — 에 적용한다. 코드 주석은 해당 없음.

| 쓰지 않는다 | 대신 쓴다 |
|---|---|
| 고르다 · 고르세요 · 고릅니다 · 골라 · 골라 주세요 · 고른 · 고르면 · 고르기 | 선택하다 · 선택하세요 · 선택한 · 선택하면 |
| 두다 · 둔다 · 둡니다 · 두세요 · 둔 · 둬 | 유지됩니다 · 설정합니다 · 표시합니다 · 넣습니다(뜻에 맞게) |
| 남다 · 남는다 · 남습니다 · 남으며 · 남아 | 저장됩니다 · 기록됩니다 |
| 빠집니다 · 빠진 · 빠뜨린(기록) | 제외됩니다 · 누락된 |
| 지웁니다 | 삭제됩니다 · 해제됩니다 |
| 적어요 · 적습니다 | 입력합니다 |
| 담는 · 담습니다 | 포함하는 · 포함합니다 |
| 짜기 · 찍은 · 고쳐요 · 섭니다 · 가요(알림) | 등록 · 기록한 · 수정 · 보정 · 발송됩니다 |
| 하나도 없는 · 바뀌지 않습니다 | 없는 · 변경되지 않습니다 |

- 문서의 서술체(「~둔다 · ~남는다」)도 같다. 「유지한다 · 저장한다 · 기록한다」처럼 쓴다.
- 순우리말로 풀어 쓴 말 대신 업무 화면 표준어(입력 · 설정 · 선택 · 등록 · 기록 · 보정 · 발송 · 저장)를 쓴다.
- 문장마다 주어와 동사를 분명히 쓰고, 같은 안내 박스 안 다른 줄과 끝맺음(「~합니다」)을 맞춘다.
- 문구를 하나 고치면 같은 모양의 형제 문구(데모 · 목업 · okf 문서)도 함께 맞춘다.
- **PR 에서 반드시 확인한다.** PR 을 올리면 「PR 규칙 검사」(`.github/workflows/pr-rules.yml`)의 「문구 규칙」이 이 PR 이 새로 넣은 줄을 검사하고, 표의 말이 있으면 실패한다. 실패한 줄과 대신 쓸 말은 PR 「Files changed」의 그 줄과 검사 요약에 표시된다. 자동 리뷰(pr-agent)도 같은 기준으로 짚는다.
- 올리기 전에 `node .github/scripts/wording-check.mjs` 로 미리 확인한다(`origin/main` 과 비교).
- 검사는 표의 말 가운데 다른 뜻과 글자가 겹치지 않는 것만 잡는다. 「둔 · 둬 · 찍은 · 가요(알림)」는 검사하지 않으니 리뷰에서 확인한다.
- 옛 문구를 그대로 인용해야 하는 줄만 줄 끝(주석도 된다)에 `wording-check-ignore` 를 붙인다. 리뷰에서 이유를 확인한다.
- 표를 고치면 검사 목록(`.github/scripts/wording-check.mjs` 의 `RULES`)과 다른 whale-erp 저장소(front · staff · api · pickup · pickup-app)도 함께 고친다.

## 화면 이동 · 뒤로가기

명세 보관소 whale-erp-pickup PL-NAVBCK(화면 이동 · 뒤로가기 정책)를 따른다. 화면마다 따로 정하지 않는다.

- 화면 목록(NAV-15) · 공통 뒤로가기(NAV-18) · 공통 머리줄은 첫 화면을 만들 때 Dart 로 만든다. 그 전까지 PR 자동 검사는 없고 리뷰에서 확인한다.
- 화면 코드에서 `Navigator.pop` · `PopScope` 등으로 뒤로가기를 직접 다루지 않고 공통 함수 하나로만 처리한다(NAV-18).
- 만들 순서와 검사 계획은 `docs/plans/2026-12-22-화면-이동-뒤로가기.md` 에 있다.

## 워크트리

워크트리는 저장소 안이 아니라 플랫폼별 루트 아래에 만든다.

| 플랫폼 | 루트 |
|---|---|
| Windows | `C:\workspace\.whale-erp-worktrees\<프로젝트>\` |
| macOS / Linux | `~/.whale-erp-worktrees/<프로젝트>/` |

`<프로젝트>` 는 저장소 디렉터리 이름이다 (이 저장소는 `whale-erp-pickup`). 여러 저장소가
같은 루트를 쓰므로 한 단계 나눠 이름이 섞이지 않게 한다.

워크트리 이름은 세계 관광 명소 이름(소문자, 영문)으로, 그 워크트리에서 만드는
브랜치 이름은 포켓몬 이름(소문자, 영문)으로 짓는다. `git worktree list` 와
`git branch` 로 이미 쓰는 이름을 각각 피한다. 특별한 주문이 없으면 항상 `main` 을
기준으로 분기한다 (현재 체크아웃된 브랜치가 아니라).

```bash
git worktree add ~/.whale-erp-worktrees/whale-erp-pickup/machupicchu -b pikachu main
cp .env* ~/.whale-erp-worktrees/whale-erp-pickup/machupicchu/ 2>/dev/null
# Windows: copy .env* <루트>\whale-erp-pickup\machupicchu\
```

`.env` · `android/key.properties` 등은 git 이 관리하지 않아 새 워크트리에 따라오지 않는다.
필요하면 워크트리를 만든 직후 메인 체크아웃에서 복사한다.
