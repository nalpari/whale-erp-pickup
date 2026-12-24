# docs

| 파일 | 내용 | 누가 고치나 |
| --- | --- | --- |
| [progress.md](progress.md) | 계획(명세 보관소 「WHALE ERP PICKUP」)과 현재 코드를 비교한 결과, 다음에 할 일 | 앱 코드를 바꾸는 커밋마다 |
| [plans/](plans/) | 코드를 고치기 전에 보는 계획 문서 | 관련 코드를 고치기 전에 |
| [화면-추가.md](화면-추가.md) | 화면을 얹는 방법 — 화면 목록 · `ScreenFrame` · `appNav` · 서버 호출 | 공통 코드(`lib/navigation/` · `lib/api/`)를 바꿀 때 |

계획은 저장소에 복사하지 않고 명세 보관소 「WHALE ERP PICKUP」(PRD · 요구사항 · 기능 · 명세 · 정책)를 기준으로 한다. 화면 퍼블리싱은 `nalpari/whale-erp-pickup-app-pub`에 있다.

## 커밋마다 분석하기

`lib/`, `android/`, `ios/`, `pubspec.yaml`, `assets/`를 바꾸는 커밋에는 `docs/progress.md` 갱신을 같이 넣는다(직원 앱 `whale-erp-staff-mobile-app`과 같은 규칙).

1. 바뀐 코드를 명세 보관소 항목과 대조해 `progress.md`의 상태 표를 고친다.
2. "다음에 할 일" 순서를 다시 매긴다.
3. 맨 아래 "분석 기록"에 한 줄을 추가한다.

`.githooks/pre-commit`이 이 규칙을 검사한다. 앱 코드가 스테이징됐는데 `docs/progress.md`가 없으면 커밋을 막는다. 클론할 때 한 번 켜 준다.

먼저 쓰고 있는 훅이 있는지 확인한다. `core.hooksPath`는 훅을 추가하는 게 아니라 git이 훅을 찾는 폴더를 바꾸는 설정이라, 그대로 켜면 기존 훅이 돌지 않는다.

```bash
git config --get core.hooksPath     # 이미 다른 폴더를 쓰고 있는지
ls "$(git rev-parse --git-common-dir)/hooks" 2>/dev/null | grep -v '\.sample$'   # 기본 폴더에 직접 넣은 훅이 있는지
```

- 첫 줄이 `.githooks`를 출력하면 이미 켜진 상태다.
- 둘 다 아무것도 출력하지 않으면 켠다: `git config core.hooksPath .githooks`
- 그 밖의 경우(다른 훅 폴더를 쓰고 있거나 기본 폴더에 훅이 있음)에는 켜지 않고 각자 판단한다.

분석이 필요 없는 커밋(오타, 주석만 고친 경우)은 이 검사만 건너뛴다: `SKIP_PROGRESS_CHECK=1 git commit ...` (`--no-verify`는 다른 훅까지 건너뛰므로 쓰지 않는다)
