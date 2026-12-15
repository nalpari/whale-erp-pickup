<!-- BEGIN:nextjs-agent-rules -->

# This is NOT the Next.js you know

This version has breaking changes — APIs, conventions, and file structure may all differ from your training data. Read the relevant guide in `node_modules/next/dist/docs/` (resolved from this file's directory; in monorepos the `next` package may not be visible from the repo root) before writing any code. Heed deprecation notices.

This block is written and re-added by `next dev` — verify at `node_modules/next/dist/server/lib/generate-agent-files.js`. Removing it from a diff only re-creates the uncommitted change; committing it with your work keeps the tree clean.

<!-- END:nextjs-agent-rules -->

## 이 저장소

WHALE ERP 픽업오더 **고객 모바일 웹**(Next.js)이다. 서버는 whale-erp-api 의 `/pickup/*`
모듈, 앱 껍데기(Flutter)는 whale-erp-pickup-app 저장소다. 요구사항 · 기능 · 명세 · 정책은
명세 보관소 whale-erp-pickup 프로젝트(PRD · 기술 구조 DC-PKTECH · 디자인 샘플 비교 DC-PKSAMP)가 기준이다.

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

DESIGN.md 는 아직 빈 틀이다. 디자인 기준은 명세 보관소 DC-PKSAMP(픽업 앱 디자인 샘플 비교)이고 기준 샘플(쟁점 PKS-1)은 아직 정하지 않았다. 정해지면 그 값을 DESIGN.md 로 옮긴 뒤 화면을 만든다. PRODUCT.md 는 명세 보관소 PRD · DC-PKTECH · DC-PKJRNY 에 적힌 사실만 담는다.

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

`.env` 등은 git 이 관리하지 않아 새 워크트리에 따라오지 않는다. 서버를 띄우려면
워크트리를 만든 직후 메인 체크아웃에서 복사한다.
