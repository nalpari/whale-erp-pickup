#!/usr/bin/env node
// 뒤로가기 규칙 검사 — 명세 보관소 whale-erp-pickup PL-NAVBCK(화면 이동 · 뒤로가기 정책)를 PR 에서 확인한다.
//
//   node .github/scripts/back-navigation-check.mjs
//
// 1. 화면 코드는 뒤로가기를 직접 부르지 않는다(NAV-18). router.back · history.back/go · popstate 는 src/lib/navigation/ 안에서만 쓴다.
// 2. 모든 화면(src/app/**/page.tsx)은 src/lib/navigation/screens.ts 화면 목록(NAV-15)에 있어야 한다.
import { readdirSync, readFileSync, existsSync, statSync } from "node:fs";
import { join, relative, sep, extname } from "node:path";
import { annotationProp, stripComments } from "./wording-check.mjs";

const NAV_DIR = "src/lib/navigation/";
const SCREENS_FILE = "src/lib/navigation/screens.ts";

/** [찾을 모양, 이름, 문자열 안도 보나] — 받는 변수 이름과 상관없이 .back · .forward 를 잡는다(onClick={router.back} · nav.back() · navigation.back()) */
export const DIRECT_BACK = [
  [/\.\s*(?:back|forward)\b(?!\s*[:=](?!=))/, "router.back · history.back"],
  [/\[\s*["'`](?:back|forward|go)["'`]\s*\]/, "history[\"back\"]", true],
  [/\{[^}]*\b(?:back|forward)\b[^}]*\}\s*=\s*(?:useRouter\s*\(|(?:window\s*\.\s*)?history\b)/, "const { back } = useRouter()"],
  [/\bhistory\s*\.\s*go\b/, "history.go()"],
  [/["'`]popstate["'`]/, "popstate 이벤트", true],
  [/\bonpopstate\b/, "onpopstate"],
];

function walk(dir) {
  if (!existsSync(dir)) return [];
  return readdirSync(dir).flatMap((name) => {
    const full = join(dir, name);
    if (statSync(full).isDirectory()) return name === "node_modules" ? [] : walk(full);
    return [full];
  });
}

const unix = (p) => relative(".", p).split(sep).join("/");

/**
 * src/app 아래 page 파일 경로를 주소로 바꾼다 — 경로 묶음 (group) · 병렬 @slot 은 주소에 들어가지 않는다.
 * 주소가 아닌 page(비공개 폴더 _x 아래, 가로채기 (.)x · (..)x 아래 — 다른 화면 위에 뜨는 것)는 null.
 */
export function routeOf(pagePath) {
  const parts = pagePath.replace(/^src\/app\/?/, "").split("/").slice(0, -1);
  if (parts.some((p) => p.startsWith("_") || /^(?:\(\.{1,3}\))+/.test(p))) return null;
  const kept = parts.filter((p) => !/^\(.*\)$/.test(p) && !p.startsWith("@"));
  return "/" + kept.join("/");
}

/** screens.ts 에 적은 path 값들 */
export function registeredPaths(source) {
  // 주석으로 막은 줄은 등록이 아니다. path 는 글자 그대로 적는다(상수로 쓰면 읽지 못한다)
  source = stripComments(source, ".ts").join("\n");
  return new Set([...source.matchAll(/\bpath\s*:\s*["'`]([^"'`]+)["'`]/g)].map((m) => m[1]));
}

/** 문자열 안의 글자는 코드가 아니다 — popstate 처럼 이벤트 이름을 문자열로 쓰는 검사식은 원래 줄로 본다 */
const blankStrings = (row) => row.replace(/(["'`])(?:\\.|(?!\1).)*\1/g, "\"\"");

export function directBackHits(text, ext) {
  const rows = stripComments(text, ext);
  const hits = [];
  rows.forEach((row, i) => {
    const code = blankStrings(row);
    for (const [re, what, inString] of DIRECT_BACK) if (re.test(inString ? row : code)) hits.push({ line: i + 1, what });
  });
  return hits;
}

function main() {
  const problems = [];
  const files = walk("src").map(unix).filter((p) => /\.[cm]?[jt]sx?$/.test(p) && !/\.(test|spec)\./.test(p));
  for (const path of files) {
    if (path.startsWith(NAV_DIR)) continue;
    for (const { line, what } of directBackHits(readFileSync(path, "utf8"), extname(path))) {
      problems.push({ path, line, message: `화면 코드에서 ${what} 를 직접 부릅니다. 공통 뒤로가기 함수(${NAV_DIR})를 씁니다 — PL-NAVBCK NAV-18` });
    }
  }
  const registered = existsSync(SCREENS_FILE) ? registeredPaths(readFileSync(SCREENS_FILE, "utf8")) : new Set();
  for (const page of files.filter((p) => /^src\/app\/(.*\/)?page\.[jt]sx?$/.test(p))) {
    const route = routeOf(page);
    if (route !== null && !registered.has(route)) {
      problems.push({ path: page, line: 1, message: `화면 「${route}」 이 화면 목록(${SCREENS_FILE})에 없습니다. 화면 종류 · 바로 열었을 때 화면을 먼저 등록합니다 — PL-NAVBCK NAV-15` });
    }
  }
  if (!problems.length) {
    console.log("뒤로가기 규칙: 위반이 없습니다.");
    return;
  }
  const inActions = process.env.GITHUB_ACTIONS === "true";
  for (const { path, line, message } of problems) {
    console.log(inActions ? `::error file=${annotationProp(path)},line=${line},title=뒤로가기 규칙::${message}` : `${path}:${line}  ${message}`);
  }
  console.log(`\n뒤로가기 규칙 위반 ${problems.length}건 — 명세 보관소 PL-NAVBCK 를 확인해 주세요.`);
  process.exitCode = 1;
}

if (process.argv[1]?.endsWith("back-navigation-check.mjs")) main();
