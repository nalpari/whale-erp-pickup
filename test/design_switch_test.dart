import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/design_app.dart';
import 'package:pickup/design/design_switch.dart';
import 'package:pickup/design/screens/components.dart';
import 'package:pickup/main.dart' as app;
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screen_frame.dart';
import 'package:pickup/navigation/screens.dart';

import 'app.dart';

final _toDesign = find.bySemanticsLabel('디자인 가이드 열기');
final _toApp = find.bySemanticsLabel('고객 앱으로 돌아가기');
final _list = find.text('화면 목록');

/// 고객 앱의 하위 화면 대신 입력칸과 긴 목록을 보인다.
class _Page extends StatefulWidget {
  const _Page();

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  var taps = 0;

  @override
  Widget build(BuildContext context) => ScreenFrame(
    screen: AppScreen.storeMain,
    bottom: SizedBox(
      height: 68,
      width: double.infinity,
      child: TextButton(
        onPressed: () => setState(() => taps++),
        child: Text('누른 횟수 $taps'),
      ),
    ),
    child: ListView(
      primary: true,
      children: [
        const TextField(),
        for (var i = 0; i < 60; i++) SizedBox(height: 40, child: Text('줄 $i')),
      ],
    ),
  );
}

Future<void> _start(WidgetTester tester, {bool page = false}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(393, 852)
    ..padding = const FakeViewPadding(top: 59, bottom: 34)
    ..viewPadding = const FakeViewPadding(top: 59, bottom: 34);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(DesignSwitch(app: memberApp()));
  await tester.pumpAndSettle();
  if (!page) return;
  final build = appNav.builder;
  appNav.builder = (screen, args) => switch (args) {
    final Widget screen => screen,
    _ when screen == AppScreen.storeMain => const _Page(),
    _ => build(screen, args),
  };
  appNav.push<void>(AppScreen.storeMain);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Android 의 밀어서 뒤로가기를 끝까지 한다.
Future<void> _gesture(WidgetTester tester) async {
  Future<void> send(String method, [double? progress]) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        SystemChannels.backGesture.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(
            method,
            progress == null
                ? null
                : {
                    'touchOffset': [5.0, 300.0],
                    'progress': progress,
                    'swipeEdge': 0,
                  },
          ),
        ),
        (_) {},
      );
  await send('startBackGesture', 0);
  await tester.pump();
  await send('updateBackGestureProgress', 0.6);
  await tester.pump();
  await send('commitBackGesture');
  await tester.pumpAndSettle();
}

Future<void> _tapStatusBar(WidgetTester tester) =>
    tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.statusBar.name,
      SystemChannels.statusBar.codec.encodeMethodCall(
        const MethodCall('handleScrollToTop'),
      ),
      (_) {},
    );

double _offset(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position
    .pixels;

void main() {
  // 전환한 채로 끝난 시험이 다음 시험에 영향을 주지 않게 고객 앱의 것으로 되돌린다.
  late AppNav nav;
  setUp(() => nav = appNav);
  tearDown(() => expect(appNav, same(nav)));

  testWidgets('버튼으로 가이드에 다녀와도 고객 앱의 화면 · 입력값 · 스크롤이 그대로다', (tester) async {
    await _start(tester, page: true);
    await tester.enterText(find.byType(TextField), '라떼');
    await _tap(tester, find.text('누른 횟수 0'));
    await tester.drag(find.byType(ListView), const Offset(0, -30));
    await tester.pumpAndSettle();
    final offset = _offset(tester);
    expect(offset, greaterThan(0));
    final state = tester.state(find.byType(_Page));

    await _tap(tester, _toDesign);
    expect(appNav, isNot(same(nav)));
    expect(_list, findsOneWidget);
    expect(find.byType(_Page), findsNothing);
    expect(_toDesign, findsNothing);
    await _tap(tester, find.text('컴포넌트'));
    expect(find.byType(ComponentsPage), findsOneWidget);

    await _tap(tester, _toApp);
    expect(appNav, same(nav));
    expect(find.byType(DesignApp), findsNothing);
    expect(tester.state(find.byType(_Page)), same(state));
    expect(find.text('라떼'), findsOneWidget);
    expect(find.text('누른 횟수 1'), findsOneWidget);
    expect(_offset(tester), offset);
    // 돌아온 뒤의 ← 는 고객 앱에서 동작한다.
    await _tap(tester, find.bySemanticsLabel('뒤로가기'));
    expect(find.byType(_Page), findsNothing);
    expect(nav.tab.value, AppScreen.home);
  });

  testWidgets('가이드는 열 때마다 목록부터 보이고, 가이드의 이동은 고객 앱에 영향이 없다', (tester) async {
    await _start(tester, page: true);
    for (var i = 0; i < 2; i++) {
      await _tap(tester, _toDesign);
      expect(_list, findsOneWidget);
      await _tap(tester, find.text('컴포넌트'));
      // 가이드의 이동 기록을 비워도 고객 앱의 화면은 닫히지 않는다.
      appNav.reset(AppScreen.home);
      await tester.pumpAndSettle();
      await _tap(tester, _toApp);
      expect(find.byType(_Page), findsOneWidget);
    }
  });

  testWidgets('기기 뒤로가기는 보이는 쪽에만 간다', (tester) async {
    await _start(tester, page: true);
    await _tap(tester, _toDesign);
    await _tap(tester, find.text('컴포넌트'));
    await _back(tester);
    expect(find.byType(ComponentsPage), findsNothing);
    expect(_list, findsOneWidget);
    // 목록에서는 가이드가 종료 안내를 보인다.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('한 번 더 누르면 앱이 종료됩니다.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));

    await _tap(tester, _toApp);
    expect(find.byType(_Page), findsOneWidget);
    await _back(tester);
    expect(find.byType(_Page), findsNothing);
    expect(_toDesign, findsOneWidget);
  });

  testWidgets('Android 의 밀어서 뒤로가기도 보이는 쪽에만 간다', (tester) async {
    await _start(tester, page: true);
    await _tap(tester, _toDesign);
    await _tap(tester, find.text('컴포넌트'));
    await _gesture(tester);
    expect(find.byType(ComponentsPage), findsNothing);
    await _tap(tester, _toApp);
    expect(find.byType(_Page), findsOneWidget);
    await _gesture(tester);
    expect(find.byType(_Page), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('가이드에서 상태 표시줄을 눌러도 고객 앱의 스크롤은 그대로다', (tester) async {
    await _start(tester, page: true);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    final offset = _offset(tester);
    await _tap(tester, _toDesign);
    await _tapStatusBar(tester);
    await tester.pumpAndSettle();
    await _tap(tester, _toApp);
    expect(_offset(tester), offset);
    // 돌아오면 다시 동작한다.
    await _tapStatusBar(tester);
    await tester.pumpAndSettle();
    expect(_offset(tester), 0);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('가이드가 열린 동안 핫 리로드해도 두 앱이 섞이지 않는다', (tester) async {
    await _start(tester, page: true);
    await _tap(tester, find.text('누른 횟수 0'));
    await _tap(tester, _toDesign);
    tester.binding.buildOwner!.reassemble(tester.binding.rootElement!);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_list, findsOneWidget);
    await _tap(tester, _toApp);
    expect(tester.takeException(), isNull);
    expect(find.text('누른 횟수 1'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('뒤로가기'));
    expect(find.byType(_Page), findsNothing);
  });

  testWidgets('팝업이나 바텀시트가 열려 있으면 버튼이 없고 닫으면 다시 보인다', (tester) async {
    await _start(tester, page: true);
    // 가이드에 다녀온 뒤에도 같다.
    for (final button in [_toDesign, _toApp, _toDesign]) {
      for (final open in [
        () => appNav.confirm('확인할까요?'),
        () => appNav.popup(title: '제목'),
        () => appNav.sheet<void>(const SizedBox(height: 300)),
        () => appNav.layerSheet<void>(const SizedBox(height: 300)),
      ]) {
        expect(button, findsOneWidget);
        open();
        await tester.pumpAndSettle();
        expect(button, findsNothing);
        await _back(tester);
      }
      await _tap(tester, button);
    }
    await _tap(tester, _toApp);
    expect(find.byType(_Page), findsOneWidget);
  });

  testWidgets('바텀시트를 연달아 열어도 마지막 것을 닫아야 버튼이 보인다', (tester) async {
    await _start(tester, page: true);
    for (final button in [_toDesign, _toApp]) {
      appNav.layerSheet<void>(const SizedBox(height: 400));
      await tester.pumpAndSettle();
      // 시트 위의 시트와 팝업.
      for (final open in [
        () => appNav.sheet<void>(const TextField(autofocus: true)),
        () => appNav.popup(title: '제목'),
      ]) {
        open();
        await tester.pumpAndSettle();
        expect(button, findsNothing);
        await _back(tester);
        expect(button, findsNothing);
      }
      // 닫자마자 다른 시트를 연다.
      appNav.close();
      appNav.sheet<void>(const SizedBox(height: 300));
      await tester.pumpAndSettle();
      expect(button, findsNothing);
      await _back(tester);
      expect(button, findsOneWidget);
      // 시트 위에서 다른 화면을 열면 그 화면에서는 보인다.
      appNav.sheet<void>(const SizedBox(height: 300));
      await tester.pumpAndSettle();
      appNav.push<void>(
        AppScreen.storeInfo,
        args: const ScreenFrame(screen: AppScreen.storeInfo, child: Text('위')),
      );
      await tester.pumpAndSettle();
      expect(button, findsOneWidget);
      await _back(tester);
      expect(button, findsNothing);
      await _back(tester);
      await _tap(tester, button);
    }
  });

  testWidgets('키보드가 올라오면 버튼이 없고, 입력 중 다녀오면 키보드는 내려간다', (tester) async {
    await _start(tester, page: true);
    await tester.showKeyboard(find.byType(TextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();
    expect(_toDesign, findsNothing);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await _tap(tester, _toDesign);
    expect(tester.testTextInput.isVisible, isFalse);
    await _tap(tester, _toApp);
    expect(find.byType(_Page), findsOneWidget);
  });

  testWidgets('버튼은 하단 메뉴와 화면 아래 버튼을 가리지 않고 자리가 그대로다', (tester) async {
    await _start(tester);
    final at = tester.getRect(_toDesign);
    expect(at.overlaps(tester.getRect(find.text('마이페이지'))), isFalse);
    await _tap(tester, _toDesign);
    expect(tester.getRect(_toApp), at);
    await _tap(tester, _toApp);
    await _start(tester, page: true);
    expect(tester.getRect(_toDesign), at);
    expect(at.bottom, lessThan(tester.getRect(find.byType(TextButton)).top));
    appNav.toast('안내');
    await tester.pump();
    expect(at.bottom, lessThan(tester.getRect(find.text('안내')).top - 12));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('버튼을 끌면 손가락을 따라가고 놓은 자리에 있다. 전환되지 않는다', (tester) async {
    await _start(tester, page: true);
    final from = tester.getCenter(_toDesign);
    final g = await tester.startGesture(from);
    await g.moveBy(const Offset(-10, -20));
    await tester.pump();
    // 손가락과의 거리가 그대로다.
    expect(tester.getCenter(_toDesign), from + const Offset(-10, -20));
    await g.moveBy(const Offset(-190, -80));
    await tester.pump();
    expect(tester.getCenter(_toDesign), from + const Offset(-200, -100));
    await g.up();
    await tester.pumpAndSettle();
    final at = tester.getRect(_toDesign);
    expect(at.center, from + const Offset(-200, -100));
    expect(at.size, const Size(48, 48));
    expect(find.byType(DesignApp), findsNothing);
    expect(_offset(tester), 0);

    // 끌었다가 처음 자리에 놓아도 누른 것이 아니다.
    final back = await tester.startGesture(at.center);
    await back.moveBy(const Offset(0, 60));
    await back.moveBy(const Offset(0, -60));
    await back.up();
    await tester.pumpAndSettle();
    expect(find.byType(DesignApp), findsNothing);
    expect(tester.getRect(_toDesign), at);

    // 짧게 누르면 전환되고, 가이드에서 옮긴 자리도 함께 쓴다.
    await _tap(tester, _toDesign);
    expect(tester.getRect(_toApp), at);
    await tester.drag(_toApp, const Offset(120, 200));
    await tester.pumpAndSettle();
    expect(find.byType(DesignApp), findsOneWidget);
    final moved = tester.getRect(_toApp);
    expect(moved, at.shift(const Offset(120, 200)));
    await _tap(tester, _toApp);
    expect(tester.getRect(_toDesign), moved);
  });

  testWidgets('버튼에서 시작한 끌기는 뒤의 목록을 스크롤하지 않는다', (tester) async {
    await _start(tester, page: true);
    await tester.drag(_toDesign, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_offset(tester), 0);
  });

  testWidgets('버튼은 상태 표시줄 · 홈 막대 · 화면 밖으로 나가지 않는다', (tester) async {
    await _start(tester);
    for (final (by, at) in const [
      (Offset(-900, -900), Offset(0, 59)),
      (Offset(900, -900), Offset(393 - 48, 59)),
      (Offset(900, 1900), Offset(393 - 48, 852 - 34 - 48)),
      (Offset(-900, 0), Offset(0, 852 - 34 - 48)),
    ]) {
      await tester.drag(_toDesign, by);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(_toDesign), at);
    }
    // 화면이 돌아가거나 작아져도 안쪽에 있다.
    await tester.drag(_toDesign, const Offset(900, 0));
    await tester.pumpAndSettle();
    tester.view
      ..physicalSize = const Size(852, 393)
      ..padding = const FakeViewPadding(left: 59, right: 59, bottom: 21)
      ..viewPadding = const FakeViewPadding(left: 59, right: 59, bottom: 21);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_toDesign), const Offset(345, 393 - 21 - 48));
    tester.view
      ..physicalSize = const Size(320, 480)
      ..padding = FakeViewPadding.zero
      ..viewPadding = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_toDesign), const Offset(272, 432));
  });

  testWidgets('옮긴 뒤 숨었다가 보여도 옮긴 자리다. 새로 실행하면 처음 자리다', (tester) async {
    await _start(tester, page: true);
    final first = tester.getRect(_toDesign);
    await tester.drag(_toDesign, const Offset(-150, -250));
    await tester.pumpAndSettle();
    final at = first.shift(const Offset(-150, -250));
    expect(tester.getRect(_toDesign), at);
    appNav.sheet<void>(const SizedBox(height: 300));
    await tester.pumpAndSettle();
    expect(_toDesign, findsNothing);
    await _back(tester);
    expect(tester.getRect(_toDesign), at);

    // 끄는 도중에 키보드가 올라와도 멈춘 자리에 다시 보인다.
    final g = await tester.startGesture(at.center);
    await g.moveBy(const Offset(30, 40));
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();
    expect(_toDesign, findsNothing);
    await g.up();
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(tester.getRect(_toDesign), at.shift(const Offset(30, 40)));

    await tester.pumpWidget(const SizedBox());
    await _start(tester);
    expect(tester.getRect(_toDesign), first);
  });

  testWidgets('끄는 동안 조금 커지고 「동작 줄이기」면 커지지 않는다', (tester) async {
    for (final still in [false, true]) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(reduceMotion: still);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(const SizedBox());
      await _start(tester);
      final g = await tester.startGesture(tester.getCenter(_toDesign));
      await g.moveBy(const Offset(-40, -40));
      await tester.pumpAndSettle();
      expect(tester.getSize(_toDesign).width, 48);
      expect(
        tester.getRect(_toDesign).width,
        closeTo(still ? 48 : 48 * 1.08, 0.01),
      );
      await g.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(_toDesign).width, 48);
    }
  });

  testWidgets('고객 앱만 켜거나 가이드만 켜면 버튼이 없다', (tester) async {
    for (final only in [memberApp(), const DesignApp()]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(only);
      await tester.pumpAndSettle();
      expect(_toDesign, findsNothing);
      expect(_toApp, findsNothing);
    }
  });

  testWidgets('개발용으로 고객 앱을 실행하면 버튼이 있다', (tester) async {
    app.main();
    await tester.pump(const Duration(seconds: 1));
    expect(_toDesign, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
