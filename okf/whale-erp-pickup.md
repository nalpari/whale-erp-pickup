---
type: Application
title: Whale ERP Pickup
description: Next.js 16 App Router 픽업오더 고객 모바일 웹(Whale ERP).
resource: https://github.com/nalpari/whale-erp-pickup
tags: [erp, pickup, nextjs]
sources:
  - { id: package-json, resource: ../package.json, title: Dependency manifest }
  - { id: app-dir, resource: ../src/app, title: App Router entry }
  - { id: design-md, resource: ../DESIGN.md, title: Design system }
generated: { by: claude-code/opus-5.5, at: 2026-12-15T08:19:50Z }
---

# Stack

| Piece      | Version | Notes                                   |
|------------|---------|-----------------------------------------|
| Next.js    | 16.3.3  | App Router, React Compiler enabled.     |
| React      | 19.2.8  | `react-dom` at the same version.        |
| TypeScript | ^5      | Strict config in `tsconfig.json`.       |
| Tailwind   | ^4      | Via `@tailwindcss/postcss`.             |
| pnpm       | 11.18.0 | `packageManager` 로 고정. npm 사용 금지. |

직원 근무 앱(whale-erp-new-staff)과 같은 버전이다.

# Layout

* `src/app/` - App Router entry (`layout.tsx`, `page.tsx`, `globals.css`). 지금은 기본 페이지 `/` 하나뿐이고 기능 화면은 없다.
* 서버는 whale-erp-api 의 `/pickup/*` 모듈이다. 주소는 환경 변수 `API_BASE_URL`(`.env.example`).
* `DESIGN.md` - 제목 · 절 이름만 있는 빈 틀. 디자인 기준은 명세 보관소 DC-PKSAMP(픽업 앱 디자인 샘플 비교)이고, 기준 샘플(쟁점 PKS-1)이 정해지면 그 값을 옮긴다. `PRODUCT.md` - 명세 보관소 PRD · DC-PKTECH · DC-PKJRNY 에서 옮긴 제품 사실.
