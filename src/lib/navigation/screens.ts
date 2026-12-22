// 화면 목록 — 명세 보관소 whale-erp-pickup PL-NAVBCK(화면 이동 · 뒤로가기 정책) NAV-15 와 같게 유지한다.
// 새 화면(src/app/**/page.tsx)을 만들면 여기에 먼저 한 줄을 더한다. 없으면 PR 규칙 검사(back-navigation-check)가 실패한다.
// 공통 머리줄 · 공통 뒤로가기 함수가 이 목록으로 ← · X 자리와 「바로 열었을 때」 갈 화면을 정한다(docs/plans/2026-12-22-화면-이동-뒤로가기.md).

/** NAV-01 화면 종류 — 바텀시트 · 확인창은 주소가 없어 여기에 넣지 않는다 */
export type ScreenKind =
  | "tab" // 탭 첫 화면: ← 없음
  | "sub" // 하위 화면: ← 와 화면명
  | "modal" // 풀팝업: 화면명과 X
  | "flowEnd"; // 흐름 끝(주문완료): ← 없음, 앱 안에서 온 기기 뒤로가기는 홈(NAV-08)

export type Screen = {
  /** src/app 아래 주소. 경로 묶음 (group) 은 빼고, 동적 구간은 [orderId] 처럼 쓴다 */
  path: string;
  /** 머리줄 화면명 */
  name: string;
  kind: ScreenKind;
  /**
   * NAV-05 · NAV-15 앱 밖(푸시 · 링크)에서 바로 열어 돌아갈 화면이 없을 때 ← · 기기 뒤로가기가 갈 주소. 탭 첫 화면은 null.
   * 앱 안에서 왔을 때의 목적지는 화면 종류가 정한다 — flowEnd 는 홈(NAV-08), 그 밖은 들어온 화면(NAV-03).
   */
  fallback: string | null;
};

export const SCREENS: readonly Screen[] = [{ path: "/", name: "홈", kind: "tab", fallback: null }];
