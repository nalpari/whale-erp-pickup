import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/design/screens/my_page_screen.dart';
import 'package:pickup/design/screens/settings_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/bottom_nav.dart';
import 'package:pickup/widgets/layer_sheet.dart';
import 'package:pickup/widgets/select_options.dart';

const _list = Text('목록');
const _screen = BackScope(
  screen: AppScreen.search,
  child: SettingsSampleScreen(),
);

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

Finder _row(int i) => find.byType(SettingRow).at(i);

List<bool> _values(WidgetTester tester) => tester
    .widgetList<SettingRow>(find.byType(SettingRow))
    .map((r) => r.value)
    .toList();

Future<void> _press(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find
          .ancestor(
            of: find.textContaining('저장되었습니다.'),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

void main() {
  setUp(() => appNav.toastMotion = true);
  tearDown(() => appNav.toastMotion = false);

  testWidgets('시안과 자리가 같다', (tester) async {
    await _open(tester, _screen, size: const Size(375, 758));
    // 시안의 자리에서 가짜 상태바 54 를 뺀다.
    Rect rect(Finder f) => tester.getRect(f).translate(0, 54);
    for (final (i, top) in [109.0, 192.0, 275.0].indexed) {
      expect(rect(_row(i)), Rect.fromLTRB(22, top, 353, top + 72));
      final toggle = rect(
        find.descendant(of: _row(i), matching: find.byType(AnimatedContainer)),
      );
      expect(toggle, Rect.fromLTWH(305, top + 22, 48, 28));
    }
    final note = rect(_text('가까운 매장을 찾으려면 기기 설정에서 위치정보 권한을 허용해 주세요.'));
    expect((note.left, note.top, note.height), (22, 361, 46));
    expect(_values(tester), [true, false, false]);
    expect(find.byType(BottomNav), findsNothing);
  });

  testWidgets('마케팅은 바로 바뀌고 항목과 일시를 알린다', (tester) async {
    await _open(tester, _screen);
    for (final (i, on, name) in [
      (0, false, r'마케팅 Push 알림 동의 철회'),
      (0, true, r'마케팅 Push 알림 동의'),
      (1, true, r'마케팅 문자\(SMS\) 수신 동의'),
    ]) {
      await _press(tester, _row(i));
      expect(_values(tester)[i], on);
      expect(
        find.textContaining(
          RegExp(
            '^저장되었습니다\\.\n$name · \\d\\d\\.\\d\\d\\.\\d\\d \\d\\d:\\d\\d\$',
          ),
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('위치기반서비스는 약관에 동의해야 켜지고 끌 때는 묻지 않는다', (tester) async {
    await _open(tester, _screen);
    for (final close in <Future<void> Function()>[
      () => tester.tap(_text('취소')),
      () => tester.binding.handlePopRoute(),
      () => tester.tapAt(const Offset(180, 20)),
    ]) {
      await _press(tester, _row(2));
      expect(find.byType(LayerSheet), findsOneWidget);
      await close();
      await tester.pumpAndSettle();
      expect(find.byType(LayerSheet), findsNothing);
      expect(_values(tester)[2], isFalse);
      expect(find.text('저장되었습니다.'), findsNothing);
    }
    await _press(tester, _row(2));
    await _press(tester, _text('동의'));
    expect(_values(tester)[2], isTrue);
    expect(find.text('저장되었습니다.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await _press(tester, _row(2));
    expect(find.byType(LayerSheet), findsNothing);
    expect(_values(tester)[2], isFalse);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('마이페이지에서 열고, 바꾼 값은 다시 열어도 유지된다', (tester) async {
    await _open(
      tester,
      const BackScope(
        screen: AppScreen.search,
        child: HomeSampleTabs(tab: SampleTab.myPage),
      ),
    );
    await _press(tester, _text('환경설정'));
    await _press(tester, _row(1));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await _press(tester, find.bySemanticsLabel('뒤로가기'));
    expect(find.byType(SettingsSampleScreen), findsNothing);
    expect(find.byType(MyPageSampleScreen), findsOneWidget);
    await _press(tester, _text('환경설정'));
    expect(_values(tester), [true, true, false]);
  });

  testWidgets('낭독기는 이름과 켜짐을 한 번에 읽는다', (tester) async {
    await _open(tester, _screen);
    expect(
      tester.getSemantics(_row(0)),
      isSemantics(
        label: '마케팅 Push 알림 동의',
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('작은 화면 · 큰 글자에서도 넘치지 않는다', (tester) async {
    for (final text in [1.0, 2.0, 3.0]) {
      await _open(tester, _screen, size: const Size(320, 568), text: text);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(_row(2));
      await tester.pumpAndSettle();
      await _press(tester, _row(2));
      expect(tester.takeException(), isNull);
      expect(tester.getRect(_text('동의')).bottom, lessThan(568));
    }
  });

  testWidgets('안내는 아래에서 올라왔다가 아래로 사라진다', (tester) async {
    await _open(tester, _screen);
    final toast = find.textContaining('저장되었습니다.');
    await tester.tap(_row(0));
    await tester.pump();
    final low = tester.getRect(toast).top;
    expect(_opacity(tester), 0);
    await tester.pumpAndSettle();
    final top = tester.getRect(toast).top;
    expect(low - top, closeTo(24, 0.1));
    expect(_opacity(tester), 1);
    // 보이는 동안 또 바꾸면 글만 바뀌고 2초를 다시 센다.
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.tap(_row(1));
    await tester.pump();
    expect(toast, findsOneWidget);
    expect(find.textContaining('문자(SMS) 수신 동의 ·'), findsOneWidget);
    expect((tester.getRect(toast).top, _opacity(tester)), (top, 1));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(_opacity(tester), 1);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getRect(toast).top, greaterThan(top));
    expect(_opacity(tester), lessThan(1));
    await tester.pumpAndSettle();
    expect(toast, findsNothing);
  });

  testWidgets('사라지는 중이거나 한 번에 두 번 불러도 안내는 하나다', (tester) async {
    await _open(tester, _screen);
    appNav
      ..toast('첫째')
      ..toast('둘째');
    await tester.pumpAndSettle();
    expect(find.text('첫째'), findsNothing);
    expect(find.text('둘째'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pump(const Duration(milliseconds: 100));
    appNav.toast('셋째');
    await tester.pumpAndSettle();
    expect(find.text('둘째'), findsNothing);
    expect(find.text('셋째'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('셋째'), findsNothing);
  });
}
