import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/design/screens/my_page_screen.dart';
import 'package:pickup/design/screens/terms_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/bottom_nav.dart';
import 'package:pickup/widgets/layer_sheet.dart';
import 'package:pickup/widgets/menu_row.dart';

const _list = Text('목록');
const _screen = BackScope(screen: AppScreen.search, child: TermsSampleScreen());
const _names = [
  '서비스 이용약관',
  '개인정보 처리방침',
  '위치기반서비스 이용약관',
  '전자금융거래 이용약관',
  '마케팅 정보 수신 동의',
  '[카드 등록] 개인정보 제3자 제공 동의',
  '오픈소스 라이선스',
];

/// 가이드처럼 목록 위에 [screen] 을 연다.
Future<void> _open(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(375, 900),
  double text = 1,
}) async {
  await tester.runAsync(() async {
    final font = FontLoader(AppText.family);
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Pretendard-$w.otf'));
    }
    await font.load();
  });
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  appNav.builder = (screen, args) =>
      screen == AppScreen.home ? _list : args! as Widget;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      navigatorKey: appNav.navigatorKey,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(text)),
        child: app!,
      ),
      onGenerateRoute: (_) => null,
      onGenerateInitialRoutes: (_) => appNav.initialRoutes(AppScreen.home),
    ),
  );
  appNav.push<void>(AppScreen.search, args: screen);
  await tester.pumpAndSettle();
}

/// 붙임 문자를 뺀 글로 찾는다.
Finder _text(String text) => find.byWidgetPredicate(
  (w) =>
      w is Text &&
      (w.data ?? w.textSpan!.toPlainText(includeSemanticsLabels: false))
              .replaceAll('\u2060', '') ==
          text,
);

Finder _row(int i) => find.byType(MenuRow).at(i);

Future<void> _press(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('시안과 순서와 자리가 같다', (tester) async {
    await _open(tester, _screen, size: const Size(375, 758));
    expect(
      tester.widgetList<MenuRow>(find.byType(MenuRow)).map((r) => r.name),
      _names,
    );
    for (final (i, name) in _names.indexed) {
      // 시안의 자리에서 가짜 상태바 54 를 뺀다. 줄은 109 에서 시작하고 높이는 72 다.
      final row = tester.getRect(_row(i)).translate(0, 54);
      expect((row.top, row.height), (109.0 + 72 * i, 72));
      expect(tester.getRect(_text(name)).left, 22);
    }
    expect(find.byType(BottomNav), findsNothing);
  });

  testWidgets('항목마다 그 이름의 본문 시트가 열리고 닫힌다', (tester) async {
    await _open(tester, _screen);
    for (final (i, name) in _names.indexed) {
      await _press(tester, _row(i));
      expect(tester.widget<LayerSheet>(find.byType(LayerSheet)).title, name);
      expect(_text('취소'), findsNothing);
      await _press(tester, _text('확인'));
      expect(find.byType(LayerSheet), findsNothing);
      expect(find.byType(TermsSampleScreen), findsOneWidget);
    }
  });

  testWidgets('시트는 뒤로가기와 어둠으로도 닫히고 화면은 그대로다', (tester) async {
    await _open(tester, _screen);
    for (final close in <Future<void> Function()>[
      () => tester.binding.handlePopRoute(),
      () => tester.tapAt(const Offset(180, 20)),
    ]) {
      await _press(tester, _row(0));
      await close();
      await tester.pumpAndSettle();
      expect(find.byType(LayerSheet), findsNothing);
      expect(find.byType(TermsSampleScreen), findsOneWidget);
    }
  });

  testWidgets('마이페이지의 「약관 및 정책」으로 열고 돌아온다', (tester) async {
    await _open(
      tester,
      const BackScope(
        screen: AppScreen.search,
        child: HomeSampleTabs(tab: SampleTab.myPage),
      ),
    );
    await _press(tester, _text('약관 및 정책'));
    expect(find.byType(TermsSampleScreen), findsOneWidget);
    await _press(tester, find.bySemanticsLabel('뒤로가기'));
    expect(find.byType(TermsSampleScreen), findsNothing);
    expect(find.byType(MyPageSampleScreen), findsOneWidget);
  });

  testWidgets('작은 화면 · 큰 글자에서도 넘치지 않는다', (tester) async {
    for (final text in [1.0, 2.0, 3.0]) {
      await _open(tester, _screen, size: const Size(320, 568), text: text);
      await tester.ensureVisible(_row(6));
      await tester.pumpAndSettle();
      await _press(tester, _row(6));
      expect(tester.takeException(), isNull);
      expect(tester.getRect(_text('확인')).bottom, lessThan(568));
    }
  });
}
