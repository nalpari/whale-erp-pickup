import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/main.dart';
import 'package:pickup/member/demo_member_api.dart';
import 'package:pickup/member/member_api.dart';
import 'package:pickup/member/member_scope.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screen_frame.dart';
import 'package:pickup/navigation/screens.dart';

/// 화면을 바꿔 끼워 공통 뒤로가기만 본다.
Widget Function(AppScreen, Object?)? _override;

/// 회원으로 시작해 홈이 첫 화면이다.
PickupApp _app() => PickupApp(
  key: UniqueKey(),
  session: MemberSession(
    DemoMemberApi(),
    const Member(email: 'a@whale.test', name: '김지영', phone: '01012345678'),
  ),
);

Future<void> _start(WidgetTester tester) async {
  await tester.pumpWidget(_app());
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
    await _start(tester);
    appNav.push<void>(AppScreen.storeMain);
    await tester.pumpAndSettle();
    expect(find.byTooltip('뒤로'), findsOneWidget);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.text('홈 준비 중'), findsOneWidget);

    appNav.push<void>(AppScreen.storeMain);
    await tester.pumpAndSettle();
    await _systemBack(tester);
    expect(find.byTooltip('뒤로'), findsNothing);
  });

  testWidgets('바로 연 하위 화면의 ← 는 화면 목록의 바로 열었을 때 화면이다(NAV-05)', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    appNav.reset(AppScreen.storeInfo);
    await tester.pumpAndSettle();
    await _systemBack(tester);
    expect(find.text('점포 메인'), findsOneWidget);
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
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pump();
    expect(find.text('결제를 처리하고 있습니다.'), findsOneWidget);
    appNav.messengerKey.currentState!.removeCurrentSnackBar();
    await tester.pump();
    await tester.flingFrom(const Offset(5, 400), const Offset(200, 0), 1000);
    await tester.pump();
    expect(find.text('결제를 처리하고 있습니다.'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('점포 메인'), findsOneWidget);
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
  });
}

class _Shell extends StatelessWidget {
  const _Shell();

  @override
  Widget build(BuildContext context) =>
      const ScreenFrame(screen: AppScreen.home, child: Text('홈 준비 중'));
}
