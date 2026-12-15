# whale-erp-pickup

WHALE ERP 픽업오더 고객 모바일 웹(Next.js). 서버는 whale-erp-api 의 `/pickup/*` 모듈이고, 앱 껍데기(Flutter)는 whale-erp-pickup-app 저장소에 있다. 명세는 명세 보관소 whale-erp-pickup 프로젝트(PRD · 기술 구조 DC-PKTECH · 디자인 샘플 비교 DC-PKSAMP)가 기준이다.

## 실행

pnpm 을 쓴다.

```bash
cp .env.example .env   # 값을 채운다
pnpm install
pnpm dev               # http://localhost:3000
```

확인: `pnpm lint` · `pnpm exec tsc --noEmit`(먼저 `pnpm build` 로 라우트 타입을 만든다) · `pnpm build`
