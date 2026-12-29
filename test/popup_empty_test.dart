import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/design_app.dart';
import 'package:pickup/design/screens/components.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/widgets/app_icon.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/empty_view.dart';
import 'package:pickup/widgets/layer_popup.dart';
import 'package:pickup/widgets/motion.dart';

const _title = '[접수완료] 아메리카노 1개';
const _body = TextSpan(
  children: [
    TextSpan(text: '픽업번호 : '),
    TextSpan(text: '100', style: LayerPopup.strong),
    TextSpan(text: '\n상품이 제조중 입니다.'),
  ],
);

Future<void> _font(WidgetTester tester) => tester.runAsync(
  () => (FontLoader(
    AppText.family,
  )..addFont(rootBundle.load('assets/fonts/Pretendard-Regular.otf'))).load(),
);

Future<void> _show(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(375, 812),
  double text = 1,
  bool still = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      navigatorKey: appNav.navigatorKey,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(text),
          disableAnimations: still,
        ),
        child: app!,
      ),
      home: Material(child: Center(child: child)),
    ),
  );
}

double _popupScale(WidgetTester tester) => tester
    .widgetList<ScaleTransition>(
      find.ancestor(
        of: find.byType(LayerPopup),
        matching: find.byType(ScaleTransition),
      ),
    )
    .first
    .scale
    .value;

void main() {
  testWidgets('팝업의 크기와 자리가 시안과 같다', (tester) async {
    // 본문의 줄 높이는 가이드 값 1.5 라 두 줄이 시안(1.4)보다 2 높다.
    await _font(tester);
    await _show(
      tester,
      LayerPopup(
        title: _title,
        body: _body,
        onOk: () {},
        cancel: '취소',
        onCancel: () {},
      ),
    );
    final box = tester.getRect(find.byType(LayerPopup));
    expect(box.size, const Size(275, 211));
    final cancel = tester.getRect(find.widgetWithText(AppButton, '취소'));
    final ok = tester.getRect(find.widgetWithText(AppButton, '확인'));
    expect(cancel.topLeft - box.topLeft, const Offset(24, 127));
    expect(ok.bottomRight - box.bottomRight, const Offset(-24, -32));
    expect((cancel.width, ok.left - cancel.right), (109.5, 8));
  });

  testWidgets('확인 · 취소 · 뒤로가기 · 어둠으로 닫히고 결과를 돌려준다', (tester) async {
    await _show(tester, const SizedBox());
    for (final (close, result) in <(Future<void> Function(), bool)>[
      (() => tester.tap(find.text('확인')), true),
      (() => tester.tap(find.text('취소')), false),
      (() async => tester.binding.handlePopRoute(), false),
      (() => tester.tapAt(const Offset(20, 60)), false),
    ]) {
      bool? answer;
      appNav.popup(title: _title, body: _body).then((v) => answer = v);
      await tester.pumpAndSettle();
      expect(find.byType(LayerPopup), findsOneWidget);
      await close();
      await tester.pumpAndSettle();
      expect(find.byType(LayerPopup), findsNothing);
      expect(answer, result);
    }
  });

  testWidgets('버튼이 하나면 취소가 없고 넓게 보인다', (tester) async {
    await _show(tester, const SizedBox());
    appNav.popup(title: _title, cancel: null).ignore();
    await tester.pumpAndSettle();
    expect(find.byType(AppButton), findsOneWidget);
    expect(tester.getSize(find.byType(AppButton)).width, 227);
  });

  testWidgets('살짝 커지며 나타나고 동작 줄이기면 커지지 않는다', (tester) async {
    for (final still in [false, true]) {
      await _show(tester, const SizedBox(), still: still);
      appNav.popup(title: _title).ignore();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(
        _popupScale(tester),
        still ? 1 : inExclusiveRange(AppMotion.popupScale, 1),
      );
      await tester.pumpAndSettle();
      expect(_popupScale(tester), 1);
      appNav.close(false);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('작은 폰에서 긴 글을 2배로 키워도 넘치지 않고 버튼이 보인다', (tester) async {
    await _show(tester, const SizedBox(), size: const Size(320, 568), text: 2);
    appNav
        .popup(
          title: '[주문취소] ${'세상에서가장이름이긴커피' * 3} 20개',
          body: TextSpan(text: '매장 사정으로 주문이 취소되었습니다. ' * 6),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('확인').hitTestable(), findsOneWidget);
    expect(find.text('취소').hitTestable(), findsOneWidget);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('화면 읽기는 제목을 읽고 팝업 안에 머문다', (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, const Text('뒤 화면'));
    expect(find.semantics.byLabel('뒤 화면'), findsOne);
    appNav.popup(title: _title, body: _body).ignore();
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('뒤 화면'), findsNothing);
    expect(
      find.semantics.byPredicate(
        (n) => n.label == _title && n.flagsCollection.namesRoute,
      ),
      findsOne,
    );
    // 제목은 한 번만 읽는다.
    expect(find.semantics.byLabel(_title), findsOne);
    expect(find.semantics.byLabel('픽업번호 : 100\n상품이 제조중 입니다.'), findsOne);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('컴포넌트 화면의 [팝업 열기]로 뜨고 뒤로가기는 팝업만 닫는다', (tester) async {
    runApp(const DesignApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('컴포넌트'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('팝업 열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('팝업 열기'));
    await tester.pumpAndSettle();
    expect(find.byType(LayerPopup), findsNWidgets(4));
    // 주문 알림은 [확인] 하나다.
    expect(
      find.descendant(
        of: find.byType(LayerPopup).last,
        matching: find.byType(AppButton),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<LayerPopup>(find.byType(LayerPopup).last).cancel,
      isNull,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LayerPopup), findsNWidgets(3));
    expect(find.byType(ComponentsPage), findsOneWidget);
  });

  testWidgets('결과 없음: 시안의 크기, 둘째 줄과 버튼 자리는 선택', (tester) async {
    await _font(tester);
    await _show(
      tester,
      const EmptyView(
        icon: 'empty_store',
        title: '주변 매장이 없습니다.',
        message: '위치를 바꾸거나 검색으로 찾을 수 있습니다',
      ),
    );
    final box = tester.getRect(find.byType(EmptyView));
    expect(box.height, 189);
    expect(tester.getSize(find.byType(AppIcon)), const Size(66, 66));
    expect(tester.getRect(find.textContaining('위치를')).top - box.top, 169);

    await _show(tester, const EmptyView(icon: 'empty_cart', title: '제목'));
    expect(
      find.descendant(of: find.byType(EmptyView), matching: find.byType(Text)),
      findsOneWidget,
    );
    var taps = 0;
    await _show(
      tester,
      EmptyView(
        icon: 'empty_cart',
        title: '제목',
        action: AppButton.look('버튼', ButtonLook.line, onTap: () => taps++),
      ),
    );
    await tester.tap(find.text('버튼'));
    expect(taps, 1);
  });

  testWidgets('결과 없음: 좁은 폰에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    await _show(
      tester,
      const SingleChildScrollView(
        child: EmptyView(
          icon: 'empty_favorite',
          title: '즐겨찾는 매장이 없습니다.',
          message: '매장 화면의 찜으로 즐겨찾기에 추가합니다',
        ),
      ),
      size: const Size(320, 568),
      text: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
