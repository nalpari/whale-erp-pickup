import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/design_app.dart';
import 'package:pickup/design/screens/components.dart';
import 'package:pickup/design/screens/guide_screen.dart';
import 'package:pickup/widgets/layer_popup.dart';
import 'package:pickup/widgets/layer_sheet.dart';
import 'package:pickup/widgets/menu_row.dart';
import 'package:pickup/widgets/select_options.dart';

/// 가이드 목록에서 디자인 가이드를 연다.
Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(375, 812),
  double text = 1,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  runApp(DesignApp(key: UniqueKey()));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, '디자인 가이드'));
  await tester.pumpAndSettle();
  expect(find.byType(GuideScreen), findsOneWidget);
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('목록의 맨 위에서 열고 돌아온다', (tester) async {
    await _open(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(GuideScreen), findsNothing);
    final first = tester.widget<ListTile>(find.byType(ListTile).first);
    expect((first.title! as Text).data, '디자인 가이드');
  });

  testWidgets('위의 묶음 이름을 누르면 그 묶음으로 옮긴다', (tester) async {
    await _open(tester);
    for (final (name, title) in [
      ('색', '색'),
      ('화면 틀', '화면 틀'),
      ('문구', '문구'),
      ('순서', '만드는 순서'),
    ]) {
      await tester.ensureVisible(find.text(name).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).first);
      await tester.pumpAndSettle();
      // 머리줄(60)과 묶음 이름 줄(49) 아래 32 에 제목이 온다.
      expect(
        tester.getRect(find.text(title).last).top,
        closeTo(60 + 49 + 32, 2),
        reason: name,
      );
    }
  });

  testWidgets('색과 글자는 코드의 값을 그대로 보인다', (tester) async {
    await _open(tester);
    expect(find.text('AppColors.primary  #4D4DDC'), findsOneWidget);
    expect(find.text('AppColors.dim  #000000 50%'), findsOneWidget);
    expect(
      find.textContaining(
        'AppText.headline  크기 20, 굵기 700',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('비슷한 화면을 열고 가이드로 돌아온다', (tester) async {
    await _open(tester);
    for (final name in [
      '목록과 검색',
      '입력하고 저장하기',
      '자세한 내용 보기',
      '설정과 메뉴 줄',
      '끝났음을 알리기',
      '비어 있을 때',
      '컴포넌트 모음',
    ]) {
      await _tap(tester, find.widgetWithText(MenuRow, name));
      expect(find.byType(GuideScreen), findsNothing, reason: name);
      if (name == '컴포넌트 모음') {
        expect(find.byType(ComponentsPage), findsOneWidget);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(GuideScreen), findsOneWidget, reason: name);
    }
  });

  testWidgets('팝업 · 바텀시트 · 토스트를 눌러서 본다', (tester) async {
    await _open(tester);
    await _tap(tester, find.text('팝업 열기'));
    expect(find.byType(LayerPopup), findsOneWidget);
    await _tap(
      tester,
      find.descendant(of: find.byType(LayerPopup), matching: find.text('확인')),
    );
    expect(find.byType(LayerPopup), findsNothing);

    await _tap(tester, find.text('바텀시트 열기'));
    expect(find.byType(LayerSheet), findsOneWidget);
    await _tap(
      tester,
      find.descendant(of: find.byType(LayerSheet), matching: find.text('확인')),
    );
    expect(find.byType(LayerSheet), findsNothing);
    expect(find.byType(GuideScreen), findsOneWidget);

    final before = find.text('저장되었습니다.').evaluate().length;
    await tester.tap(find.text('토스트 보기'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('저장되었습니다.'), findsNWidgets(before + 1));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('저장되었습니다.'), findsNWidgets(before));
  });

  testWidgets('확인 목록은 하나씩 체크한다', (tester) async {
    await _open(tester);
    final all = find.byType(CheckOption);
    expect(all, findsNWidgets(11));
    await _tap(tester, all.first);
    expect(tester.widget<CheckOption>(all.first).value, isTrue);
    expect(tester.widget<CheckOption>(all.last).value, isFalse);
  });

  test('화면의 좌우 여백은 숫자로 넣지 않고 AppSpace 를 쓴다', () {
    // 화면 여백이 아닌 곳: 스플래시의 가운데 글, 홈의 머리줄, 회원탈퇴의 회색 카드 안.
    const inside = [
      'splash_screen.dart',
      'home_screen.dart',
      'leave_screen.dart',
    ];
    final raw = RegExp(r'fromLTRB\(\s*2[246],|horizontal: 2[246]\b');
    final files = Directory('lib/design')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !inside.any(f.path.endsWith));
    expect(files.length, greaterThan(30));
    for (final f in files) {
      expect(raw.allMatches(f.readAsStringSync()), isEmpty, reason: f.path);
    }
  });

  testWidgets('좁은 폰에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    await _open(tester, size: const Size(320, 14000), text: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('누르는 칸은 모두 44 이상이고 이름이 있다', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, size: const Size(375, 9000));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
