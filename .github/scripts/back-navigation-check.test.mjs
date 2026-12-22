// node --test .github/scripts/back-navigation-check.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { directBackHits, registeredPaths, routeOf } from "./back-navigation-check.mjs";

test("화면 코드의 직접 뒤로가기를 찾는다", () => {
  const text = ["router.back();", "window.history.go(-1);", "addEventListener('popstate', f);", "useRouter().back"].join("\n");
  assert.deepEqual(directBackHits(text, ".tsx").map((h) => h.line), [1, 2, 3, 4]);
});

test("주석 · 문자열 속 설명은 넘어간다", () => {
  const text = ["// router.back() 은 쓰지 않는다", "router.push('/home');", "const s = 'goBack';"].join("\n");
  assert.deepEqual(directBackHits(text, ".tsx"), []);
});

test("page 파일 경로를 주소로 바꾼다", () => {
  assert.equal(routeOf("src/app/page.tsx"), "/");
  assert.equal(routeOf("src/app/(tabs)/orders/[orderId]/page.tsx"), "/orders/[orderId]");
  assert.equal(routeOf("src/app/stores/@modal/page.tsx"), "/stores");
});

test("화면 목록의 path 값을 읽는다", () => {
  const src = `export const SCREENS = [{ path: "/", kind: "tab" }, { path: "/orders/[orderId]", kind: "sub" }];`;
  assert.deepEqual([...registeredPaths(src)], ["/", "/orders/[orderId]"]);
});
