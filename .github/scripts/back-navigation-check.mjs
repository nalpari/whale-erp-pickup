#!/usr/bin/env node
// 뒤로가기 규칙 검사 — 명세 보관소 whale-erp-pickup PL-NAVBCK(화면 이동 · 뒤로가기 정책)를 PR 에서 확인한다.
//
//   node .github/scripts/back-navigation-check.mjs
//
// 화면 코드(lib/ 의 .dart, lib/navigation/ · 앱 연결부 lib/main.dart 제외)는 뒤로가기 · 머리줄 · 창 띄우기를 직접 하지 않고
// lib/navigation/ 의 공통 함수(appNav · ScreenFrame · BackScope)만 쓴다(NAV-12 · NAV-13 · NAV-18).
// 화면 목록(NAV-15)에 없는 화면은 ScreenFrame 이 AppScreen 을 받아야 하므로 컴파일에서 걸러진다.
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
import { annotationProp, stripComments } from "./wording-check.mjs";

const NAV_DIR = "lib/navigation/";
const APP_ENTRY = "lib/main.dart";

/** [찾을 모양, 이름, 대신 쓸 것] */
export const DIRECT = [
  [/\bNavigator(?:State)?\b|\.\s*navigator\b|\bnavigatorKey\b/, "Navigator", "appNav.push · replace · reset · back"],
  [/\b(?:PopScope|WillPopScope)\b/, "PopScope", "ScreenFrame 의 dirty · busy"],
  [/\b(?:BackButton|CloseButton)\b|\bIcons\s*\.\s*arrow_back\w*|\bCupertinoIcons\s*\.\s*back\b/, "← 아이콘", "ScreenFrame 머리줄"],
  [/\b\w*(?:Scaffold|NavigationBar|AppBar)\b/, "Scaffold · AppBar", "ScreenFrame"],
  [/\bshow(?:Adaptive)?(?:Dialog|ModalBottomSheet|BottomSheet|CupertinoDialog|CupertinoModalPopup|CupertinoSheet|GeneralDialog)\b/, "확인창 · 바텀시트 직접 띄우기", "appNav.confirm · alert · sheet"],
];

/** 문자열 안의 글자는 코드가 아니다 */
const blankStrings = (row) => row.replace(/(["'])(?:\\.|(?!\1).)*\1/g, '""');

export function directHits(text) {
  const hits = [];
  stripComments(text, ".dart").forEach((row, i) => {
    const code = blankStrings(row);
    for (const [re, what, instead] of DIRECT) if (re.test(code)) hits.push({ line: i + 1, what, instead });
  });
  return hits;
}

function walk(dir) {
  return readdirSync(dir).flatMap((name) => {
    const full = join(dir, name);
    return statSync(full).isDirectory() ? walk(full) : [full];
  });
}

function main() {
  const problems = walk("lib")
    .filter((p) => p.endsWith(".dart") && !p.startsWith(NAV_DIR) && p !== APP_ENTRY)
    .flatMap((path) =>
      directHits(readFileSync(path, "utf8")).map(({ line, what, instead }) => ({
        path,
        line,
        message: `화면 코드에서 ${what} 를 직접 씁니다. ${instead} 를 씁니다 — PL-NAVBCK NAV-18`,
      })),
    );
  for (const p of problems) {
    console.log(`${p.path}:${p.line}  ${p.message}`);
    if (process.env.GITHUB_ACTIONS) console.log(`::error file=${p.path},line=${p.line}::${annotationProp(p.message)}`);
  }
  if (problems.length) {
    console.log(`\n뒤로가기 규칙 위반 ${problems.length}건 — 공통 함수(${NAV_DIR})로 바꿉니다. 방법은 docs/화면-추가.md 에 있습니다.`);
    process.exit(1);
  }
  console.log("뒤로가기 규칙: 화면 코드가 뒤로가기를 직접 다루지 않습니다.");
}

if (import.meta.url === `file://${process.argv[1]}`) main();
