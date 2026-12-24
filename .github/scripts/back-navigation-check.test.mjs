// node --test .github/scripts/back-navigation-check.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { directHits } from "./back-navigation-check.mjs";

test("화면 코드에서 뒤로가기 · 머리줄 · 창 띄우기를 직접 하면 잡는다", () => {
  const text = [
    "Navigator.of(context).pop();",
    "PopScope(canPop: false, child: x)",
    "Icon(Icons.arrow_back_ios_new)",
    "return Scaffold(body: x);",
    "showModalBottomSheet(context: c, builder: b);",
    "showDialog(context: c, builder: b);",
    "appNav.navigatorKey.currentState!.pop();",
    "ModalRoute.of(context)!.navigator!.pop();",
    "context.findAncestorStateOfType<NavigatorState>()!.pop();",
    "showAdaptiveDialog(context: c, builder: b);",
    "showCupertinoSheet(context: c, builder: b);",
    "CupertinoPageScaffold(child: x)",
    "CupertinoSliverNavigationBar()",
  ].join("\n");
  assert.deepEqual(directHits(text).map((h) => h.line), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]);
});

test("주석 · 문자열 안의 글자와 공통 함수는 통과한다", () => {
  const text = [
    "// Navigator 를 쓰지 않는다",
    "/* PopScope */ final a = 1;",
    "const msg = 'Scaffold 는 문자열';",
    "appNav.push(AppScreen.storeMain);",
    "ScreenFrame(screen: AppScreen.storeMain, child: x)",
    "ScaffoldMessenger.of(context);",
  ].join("\n");
  assert.deepEqual(directHits(text), []);
});
