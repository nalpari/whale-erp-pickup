import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/home/home_tab.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screen_frame.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/pickup_logo.dart';
import 'package:pickup/widgets/top_nav.dart';

import 'app.dart';

/// 화면을 바꿔 끼워 공통 뒤로가기만 본다.
Widget Function(AppScreen, Object?)? _override;

/// 점포 화면 대신 받은 값만 보이는 틀.
Widget _plain(AppScreen s, Object? args) => s.kind == ScreenKind.tabRoot
    ? const _Shell()
    : ScreenFrame(screen: s, child: Text('값 $args'));

/// 안내(2초)가 사라질 때까지 기다린다 — 남은 타이머가 있으면 시험이 실패한다.
Future<void> _toastGone(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 3));

/// 100ms 마다 한 장씩 [n] 장 그린다. 한 번에 건너뛰면 움직임이 진행되지 않는다.
Future<void> _frames(WidgetTester tester, int n) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _start(WidgetTester tester) async {
  await tester.pumpWidget(memberApp());
  if (_override != null) appNav.builder = _override!;
  await tester.pumpAndSettle();
}

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => _override = null);

  testWidgets('아래 탭은 홈 · 찜 · 주문내역 · 마이페이지이다', (tester) async {
    await _start(tester);
    for (final t in ['홈', '찜', '주문내역', '마이페이지']) {
      expect(find.text(t), findsWidgets);
    }
  });

  testWidgets('하위 화면은 ← 와 기기 뒤로가기로 들어온 화면에 돌아간다', (tester) async {
    _override = _plain;
    await _start(tester);
    appNav.push<void>(AppScreen.storeMain);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('뒤로가기'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('뒤로가기'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeTab), findsOneWidget);

    appNav.push<void>(AppScreen.storeMain);
    await tester.pumpAndSettle();
    await _systemBack(tester);
    expect(find.bySemanticsLabel('뒤로가기'), findsNothing);
  });

  testWidgets('바로 연 하위 화면의 ← 는 화면 목록의 바로 열었을 때 화면을 같은 값으로 연다(NAV-05)', (
    tester,
  ) async {
    _override = _plain;
    await _start(tester);
    appNav.reset(AppScreen.storeInfo, args: (storeId: 7, productId: null));
    await tester.pumpAndSettle();
    await _systemBack(tester);
    expect(find.text('점포 메인'), findsOneWidget);
    expect(find.text('값 (productId: null, storeId: 7)'), findsOneWidget);
    await _systemBack(tester);
    expect(find.text('홈 준비 중'), findsOneWidget);
  });

  testWidgets('입력한 값이 있으면 나가기 전에 확인한다(NAV-13)', (tester) async {
    _override = (s, _) => s == AppScreen.storeMain
        ? ScreenFrame(screen: s, dirty: true, child: const SizedBox())
        : const _Shell();
    await _start(tester);
    appNav.push<void>(AppScreen.storeMain);
    await tester.pumpAndSettle();
    await _systemBack(tester);
    expect(find.text('입력한 내용이 저장되지 않습니다. 나가시겠습니까?'), findsOneWidget);
    // 확인창이 위에 떠 있으면 뒤로가기는 확인창만 닫는다(NAV-12).
    await _systemBack(tester);
    expect(find.text('입력한 내용이 저장되지 않습니다. 나가시겠습니까?'), findsNothing);
    expect(find.text('점포 메인'), findsOneWidget);
    await _systemBack(tester);
    await tester.tap(find.text('나가기'));
    await tester.pumpAndSettle();
    expect(find.text('점포 메인'), findsNothing);
  });

  testWidgets('결제 응답을 기다리는 동안 뒤로가기를 막고 토스트를 보인다(NAV-08)', (tester) async {
    var taps = 0;
    _override = (s, _) => s == AppScreen.storeMain
        ? ScreenFrame(
            screen: s,
            busy: true,
            busyMessage: '결제를 처리하고 있습니다.',
            action: TextButton(onPressed: () => taps++, child: const Text('위')),
            bottom: TextButton(
              onPressed: () => taps++,
              child: const Text('아래'),
            ),
            child: const SizedBox(),
          )
        : const _Shell();
    await _start(tester);
    appNav.push<void>(AppScreen.storeMain);
    await tester.pumpAndSettle();
    await tester.tap(find.text('위'), warnIfMissed: false);
    await tester.tap(find.text('아래'), warnIfMissed: false);
    expect(taps, 0);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('결제를 처리하고 있습니다.'), findsOneWidget);
    expect(find.text('점포 메인'), findsOneWidget);
    await _toastGone(tester);
  });

  testWidgets('결제 대기 중 iOS 의 머리줄 ← · 가장자리 밀기도 막고 토스트를 보인다(NAV-08)', (
    tester,
  ) async {
    _override = (s, _) => s == AppScreen.storeMain
        ? ScreenFrame(
            screen: s,
            busy: true,
            busyMessage: '결제를 처리하고 있습니다.',
            child: const SizedBox(),
          )
        : const _Shell();
    await _start(tester);
    appNav.push<void>(AppScreen.storeMain);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('뒤로가기'));
    await tester.pump();
    expect(find.text('결제를 처리하고 있습니다.'), findsOneWidget);
    await _toastGone(tester);
    expect(find.text('결제를 처리하고 있습니다.'), findsNothing);
    await tester.flingFrom(const Offset(5, 400), const Offset(200, 0), 1000);
    await tester.pump();
    expect(find.text('결제를 처리하고 있습니다.'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('점포 메인'), findsOneWidget);
    await _toastGone(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('홈에서 기기 뒤로가기를 2초 안에 두 번 누르면 앱을 닫는다(NAV-14)', (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async {
        calls.add(c);
        return null;
      },
    );
    await _start(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('한 번 더 누르면 앱이 종료됩니다.'), findsOneWidget);
    expect(calls.where((c) => c.method == 'SystemNavigator.pop'), isEmpty);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(calls.where((c) => c.method == 'SystemNavigator.pop'), hasLength(1));
    await _toastGone(tester);
  });

  testWidgets('토스트는 부른 때부터 2초 안에 사라지고, 다시 부르면 그때부터 2초다', (tester) async {
    _override = _plain;
    await _start(tester);
    appNav.toast('안내');
    await tester.pump();
    await _frames(tester, 19);
    expect(find.text('안내'), findsOneWidget);
    // 2초가 지난 다음 장에서 사라진다(움직임은 다음 장부터 시작한다).
    await _frames(tester, 2);
    expect(find.text('안내'), findsNothing);

    appNav.toast('처음');
    await tester.pump();
    await _frames(tester, 10);
    appNav.toast('다음');
    await tester.pump();
    await _frames(tester, 19);
    expect(find.text('다음'), findsOneWidget);
    // 2초가 지난 다음 장에서 사라진다(움직임은 다음 장부터 시작한다).
    await _frames(tester, 2);
    expect(find.text('다음'), findsNothing);
  });

  testWidgets('홈 종료 안내가 사라진 뒤에 누르면 다시 안내한다(NAV-14)', (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async {
        calls.add(c);
        return null;
      },
    );
    await _start(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await _frames(tester, 21);
    expect(find.text('한 번 더 누르면 앱이 종료됩니다.'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(calls.where((c) => c.method == 'SystemNavigator.pop'), isEmpty);
    expect(find.text('한 번 더 누르면 앱이 종료됩니다.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(calls.where((c) => c.method == 'SystemNavigator.pop'), hasLength(1));
    await _toastGone(tester);
  });

  testWidgets('토스트는 바텀시트 위에 보인다', (tester) async {
    _override = _plain;
    await _start(tester);
    appNav.sheet<void>(const SizedBox(height: 600, child: Text('시트')));
    await tester.pumpAndSettle();
    appNav.toast('안내');
    await tester.pump();
    // 그리는 순서(트리 순서)가 시트보다 뒤라 시트 위에 보인다.
    final texts = [
      for (final e in collectAllElementsFrom(
        tester.binding.rootElement!,
        skipOffstage: true,
      ))
        if (e.widget case Text(data: '시트' || '안내') && final t) t.data,
    ];
    expect(texts, ['시트', '안내']);
    await _toastGone(tester);
    expect(find.text('안내'), findsNothing);
  });

  testWidgets('머리줄은 54 이고, 글자를 키우면 제목 줄만큼 커진다', (tester) async {
    Future<double> height(double scale) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: const MaterialApp(
            home: ScreenFrame(screen: AppScreen.search, child: SizedBox()),
          ),
        ),
      );
      return tester.getSize(find.byType(TopNav)).height;
    }

    expect(await height(1), ScreenFrame.headerHeight);
    expect(await height(2), 20 * 2 * 1.5);
    // 아래 선은 흰 머리줄에 가려지지 않게 그 위에 그린다.
    final line = find.ancestor(
      of: find.byType(TopNav),
      matching: find.byWidgetPredicate(
        (w) => w is Container && w.foregroundDecoration != null,
      ),
    );
    expect(line, findsOneWidget);
  });

  testWidgets('사진 위 머리줄은 위쪽을 어둡게 해 흰 상태 표시줄이 보인다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ScreenFrame(
          screen: AppScreen.storeMain,
          header: HeaderLook.overPhoto,
          child: ColoredBox(color: Colors.white),
        ),
      ),
    );
    final shade = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).gradient != null,
    );
    expect(tester.getSize(shade).height, ScreenFrame.headerHeight);
  });

  testWidgets('상태 표시줄 바탕은 흰 머리줄 · 사진 위 모두 투명하다', (tester) async {
    for (final look in HeaderLook.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: ScreenFrame(
            screen: AppScreen.storeMain,
            header: look,
            child: const SizedBox(),
          ),
        ),
      );
      final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
      );
      expect(region.value.statusBarColor, Colors.transparent, reason: '$look');
    }
  });

  testWidgets('Android 에서는 머리줄 제목이 화면 이름으로 읽힌다', (tester) async {
    Future<bool> names(TargetPlatform p) async {
      debugDefaultTargetPlatformOverride = p;
      // 같은 const 화면은 다시 그리지 않으므로 먼저 비운다.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: ScreenFrame(screen: AppScreen.search, child: SizedBox()),
        ),
      );
      debugDefaultTargetPlatformOverride = null;
      final named = find.descendant(
        of: find.byType(TopNav),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.namesRoute == true,
        ),
      );
      return named.evaluate().isNotEmpty;
    }

    expect(await names(TargetPlatform.android), isTrue);
    expect(await names(TargetPlatform.iOS), isFalse);
  });

  testWidgets('홈 로고는 장바구니가 있어도 화면 가운데에 온다', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final width in [320.0, 375.0, 402.0]) {
      tester.view.physicalSize = Size(width, 812);
      await tester.pumpWidget(
        const MaterialApp(
          home: ScreenFrame(
            screen: AppScreen.home,
            logo: PickupLogo.row(),
            action: SizedBox.square(key: Key('cart'), dimension: 44),
            child: SizedBox(),
          ),
        ),
      );
      final logo = tester.getRect(find.byType(PickupLogo));
      final cart = tester.getRect(find.byKey(const Key('cart')));
      expect(logo.size, const Size(109, 46));
      expect(logo.center.dx, width / 2);
      expect(cart.right, width - 24);
      expect(logo.right, lessThan(cart.left));
    }
  });

  testWidgets('홈은 로고를 보여도 화면 이름 「홈」으로 읽힌다', (tester) async {
    final handle = tester.ensureSemantics();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await tester.pumpWidget(
      const MaterialApp(
        home: ScreenFrame(
          screen: AppScreen.home,
          logo: PickupLogo.row(),
          child: SizedBox(),
        ),
      ),
    );
    debugDefaultTargetPlatformOverride = null;
    expect(
      find.semantics.byPredicate(
        (n) => n.label == '홈' && n.flagsCollection.namesRoute,
      ),
      findsOne,
    );
    expect(find.semantics.byLabel('WHALE PICKUP ORDER'), findsNothing);
    handle.dispose();
  });
}

class _Shell extends StatelessWidget {
  const _Shell();

  @override
  Widget build(BuildContext context) =>
      const ScreenFrame(screen: AppScreen.home, child: Text('홈 준비 중'));
}
