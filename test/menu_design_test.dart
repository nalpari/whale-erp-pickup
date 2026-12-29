import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/sample_info.dart';
import 'package:pickup/design/sample_menu.dart';
import 'package:pickup/design/sample_options.dart';
import 'package:pickup/design/screens/menu_detail_screen.dart';
import 'package:pickup/design/screens/store_info_screen.dart';
import 'package:pickup/design/screens/store_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/count_stepper.dart';
import 'package:pickup/widgets/motion.dart';
import 'package:pickup/widgets/select_options.dart';
import 'package:pickup/widgets/top_nav.dart';

const _need = '필수 옵션을 선택해 주세요';

Future<void> _show(
  WidgetTester tester,
  Widget home, {
  Size size = const Size(375, 812),
  double text = 1,
  bool still = false,
}) async {
  await tester.runAsync(
    () => (FontLoader(
      AppText.family,
    )..addFont(rootBundle.load('assets/fonts/Pretendard-Regular.otf'))).load(),
  );
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SizedBox());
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
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

/// 붙임 문자를 뺀 글로 찾는다.
Finder _text(String text) => find.byWidgetPredicate(
  (w) =>
      w is Text &&
      (w.data ?? w.textSpan!.toPlainText()).replaceAll('\u2060', '') == text,
);

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(_text(text).first).dy;

Finder _label(String name) => find.bySemanticsLabel(name).hitTestable();

AppButton _button(WidgetTester tester) =>
    tester.widget<AppButton>(find.byType(AppButton));

Future<void> _tap(WidgetTester tester, Finder of) async {
  await tester.ensureVisible(of);
  await tester.pumpAndSettle();
  await tester.tap(of);
  await tester.pumpAndSettle();
}

/// 필수 옵션을 선택한다. ICE +1,300 · 특대 +300.
Future<void> _required(WidgetTester tester) async {
  await _tap(tester, _text('ICE').last);
  await _tap(tester, _text('특대'));
}

int _cart(WidgetTester tester) =>
    tester.widget<TopNav>(find.byType(TopNav)).cartCount;

void main() {
  setUp(() => appNav.builder = (_, args) => args! as Widget);

  group('매장정보', () {
    testWidgets('시안과 자리가 같고 문구는 명세를 따른다', (tester) async {
      await _show(
        tester,
        const StoreInfoSampleScreen(),
        size: const Size(375, 1200),
      );
      // 시안의 자리에서 가짜 상태바 54 와 글자 위 여백(18 → 7, 15 → 6, 20 → 8)을 뺀다.
      for (final (text, y, trim) in [
        ('힘이나는커피생활 무교점', 131, 7),
        ('대표자명', 176, 6),
        ('사업자번호', 234, 6),
        ('매장위치', 292, 6),
        ('매장전화', 412, 6),
        ('영업시간', 470, 6),
        ('휴무일', 551, 6),
        ('매장소개/공지', 629, 8),
        ('편의시설 및 서비스', 883, 8),
        ('SNS', 980, 8),
      ]) {
        expect(_top(tester, text), closeTo(y - 54 - trim, 1.5), reason: text);
      }
      expect(_text('월화수목 07:30~21:00\n토 12:00~18:30'), findsOneWidget);
      expect(_text('금, 일'), findsOneWidget);
      expect(_text('1005004111'), findsOneWidget);
      expect(find.byType(CartButton), findsNothing);
      for (final name in ['주차시설', '화장실', '무선인터넷']) {
        expect(_text(name), findsOneWidget);
      }
    });

    testWidgets('값이 없는 줄과 내용이 없는 묶음은 없다', (tester) async {
      await _show(
        tester,
        const StoreInfoSampleScreen(
          info: SampleStoreInfo(
            owner: null,
            businessNumber: null,
            address: null,
            phone: null,
            hours: [],
            intro: null,
            notice: null,
            amenities: [],
            sns: null,
          ),
        ),
      );
      expect(_text('힘이나는커피생활 무교점'), findsOneWidget);
      for (final text in [
        '대표자명',
        '사업자번호',
        '매장위치',
        '지도보기',
        '매장전화',
        '영업시간',
        '휴무일',
        '매장소개/공지',
        '공지사항',
        '편의시설 및 서비스',
        'SNS',
      ]) {
        expect(_text(text), findsNothing, reason: text);
      }
    });

    testWidgets('소개와 공지는 있는 것만 보이고 브레이크 타임은 영업시간 아래다', (tester) async {
      await _show(
        tester,
        const StoreInfoSampleScreen(
          info: SampleStoreInfo(
            intro: null,
            breaks: ['평일 15:00~16:00'],
            closedDays: '연중무휴',
          ),
        ),
        size: const Size(375, 1300),
      );
      expect(_text('매장소개/공지'), findsOneWidget);
      expect(_text('공지사항'), findsOneWidget);
      expect(_text('연중무휴'), findsOneWidget);
      expect(_top(tester, '브레이크 타임'), greaterThan(_top(tester, '영업시간')));
      expect(_top(tester, '브레이크 타임'), lessThan(_top(tester, '휴무일')));

      await _show(
        tester,
        const StoreInfoSampleScreen(info: SampleStoreInfo(notice: null)),
      );
      expect(_text('매장소개/공지'), findsOneWidget);
      expect(_text('공지사항'), findsNothing);
    });

    testWidgets('[매장정보]와 오늘의 공지로 열고 ← 로 매장에 돌아온다', (tester) async {
      await _show(tester, const StoreSampleScreen(open: true));
      for (final open in [_text('매장정보'), _text(sampleNotice)]) {
        await _tap(tester, open);
        expect(find.byType(StoreInfoSampleScreen), findsOneWidget);
        // 매장과 같은 소개와 공지를 줄이지 않고 다 보인다.
        expect(_text(sampleIntro), findsOneWidget);
        expect(tester.widget<Text>(_text(sampleNotice)).maxLines, isNull);
        await tester.tap(_label('뒤로가기'));
        await tester.pumpAndSettle();
        expect(find.byType(StoreInfoSampleScreen), findsNothing);
        expect(find.byType(StoreSampleScreen), findsOneWidget);
      }
    });
  });

  group('메뉴상세', () {
    testWidgets('시안과 자리가 같고 제목은 메뉴 이름이다', (tester) async {
      await _show(
        tester,
        const MenuDetailSampleScreen(),
        size: const Size(375, 1400),
      );
      // 묶음의 위 여백이 가이드 값(22)이라 「옵션 설정」부터 시안보다 2 올라간다.
      for (final (text, y, trim) in [
        ('상큼한 복숭아의 달콤함과 부드러운 복숭아요거트', 497, 5.5),
        ('6,000원', 523, 6),
        ('옵션 설정', 670, 8),
        ('음료 온도', 740, 6),
        ('음료 사이즈', 883, 6),
        ('추가 선택', 1026, 6),
      ]) {
        expect(_top(tester, text), closeTo(y - 54 - trim, 1.5), reason: text);
      }
      expect(_text(sampleMenu.name), findsNWidgets(2));
      expect(tester.widget<TopNav>(find.byType(TopNav)).title, sampleMenu.name);
      final stepper = find.byWidgetPredicate(
        (w) => w is CountStepper && w.small,
      );
      expect(tester.getSize(stepper), const Size(103, 44));
      expect(_text('필수선택'), findsNWidgets(2));
      for (final (amount, count) in [
        ('+1,300원', 2),
        ('+0원', 2),
        ('+300원', 1),
        ('+8,000원', 1),
        ('+500원', 1),
      ]) {
        expect(_text(amount), findsNWidgets(count), reason: amount);
      }
      expect(find.byType(RadioOption<int>), findsNWidgets(4));
      expect(find.byType(CheckOption), findsNWidgets(3));
    });

    testWidgets('필수 옵션을 모두 선택해야 버튼이 켜지고 금액이 바로 바뀐다', (tester) async {
      await _show(tester, const MenuDetailSampleScreen());
      expect(_button(tester).text, _need);
      expect(_button(tester).onTap, isNull);
      await _tap(tester, _text('ICE').last);
      expect(_button(tester).text, _need);
      await _tap(tester, _text('특대'));
      expect(_button(tester).text, '7,600원 장바구니 담기');
      expect(_button(tester).onTap, isNotNull);

      // 라디오는 하나만 켜진다.
      await _tap(tester, _text('보통'));
      expect(_button(tester).text, '7,300원 장바구니 담기');
      await _tap(tester, _text('오크밀크로 변경'));
      expect(_button(tester).text, '7,800원 장바구니 담기');
      await _tap(tester, _text('연하게'));
      expect(_button(tester).text, '7,800원 장바구니 담기');
      await _tap(tester, _text('오크밀크로 변경'));
      expect(_button(tester).text, '7,300원 장바구니 담기');
      await _tap(tester, _label('수량 더하기'));
      expect(_button(tester).text, '14,600원 장바구니 담기');
    });

    testWidgets('샷 추가는 체크와 수량이 함께 바뀌고 금액은 한 번만 더한다', (tester) async {
      await _show(tester, const MenuDetailSampleScreen());
      await _required(tester);
      final row = find.byWidgetPredicate(
        (w) => w is CheckOption && w.label == '샷 추가',
      );
      void expectShot(int count, String amount) {
        final shot = tester.widget<CountStepper>(
          find.byWidgetPredicate((w) => w is CountStepper && w.small),
        );
        expect(shot.count, count);
        expect(tester.widget<CheckOption>(row).value, count > 0);
        expect(shot.onMinus, count > 0 ? isNotNull : isNull);
        expect(shot.onPlus, count < 5 ? isNotNull : isNull);
        expect(_button(tester).text, '$amount 장바구니 담기');
      }

      expectShot(0, '7,600원');
      // 체크로 켜고 끈다.
      await _tap(tester, _text('샷 추가'));
      expectShot(1, '15,600원');
      await _tap(tester, _text('샷 추가'));
      expectShot(0, '7,600원');
      // + 로 켜고 최대 5 까지 늘려도 금액은 그대로다.
      for (var count = 1; count <= 5; count++) {
        await _tap(tester, _label('샷 추가 더하기'));
        expectShot(count, '15,600원');
      }
      // − 로 0 이 되면 체크가 풀린다.
      for (var count = 4; count >= 0; count--) {
        await _tap(tester, _label('샷 추가 빼기'));
        expectShot(count, count > 0 ? '15,600원' : '7,600원');
      }
      // 여러 개일 때 체크를 풀면 0 이고 다시 켜면 1 이다.
      await _tap(tester, _label('샷 추가 더하기'));
      await _tap(tester, _label('샷 추가 더하기'));
      expectShot(2, '15,600원');
      await _tap(tester, _text('샷 추가'));
      expectShot(0, '7,600원');
      await _tap(tester, _text('샷 추가'));
      expectShot(1, '15,600원');
      // 줄의 금액 표기는 그대로다.
      expect(_text('+8,000원'), findsOneWidget);
    });

    testWidgets('메뉴 수량은 1 에서 20 까지다', (tester) async {
      await _show(tester, const MenuDetailSampleScreen());
      CountStepper count() => tester.widget<CountStepper>(
        find.byWidgetPredicate((w) => w is CountStepper && !w.small),
      );
      expect((count().count, count().onMinus), (1, null));
      await tester.ensureVisible(_label('수량 더하기'));
      for (var i = 1; i < 20; i++) {
        await tester.tap(_label('수량 더하기'));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect((count().count, count().onPlus), (20, null));
      await tester.tap(_label('수량 빼기'));
      await tester.pumpAndSettle();
      expect(count().count, 19);
    });

    testWidgets('준비중이면 옵션을 선택해도 「준비중」 버튼이 꺼져 있다', (tester) async {
      await _show(tester, const StoreSampleScreen(open: false));
      await _tap(tester, _text('말차코튼샷라떼'));
      expect(_text('말차코튼샷라떼'), findsNWidgets(2));
      expect((_button(tester).text, _button(tester).onTap), ('준비중', null));
      await _required(tester);
      expect((_button(tester).text, _button(tester).onTap), ('준비중', null));
    });

    testWidgets('담으면 매장으로 돌아가고 장바구니 숫자가 담은 수량만큼 늘어난다', (tester) async {
      await _show(tester, const StoreSampleScreen(open: true));
      expect(_cart(tester), 4);
      // 일시품절은 열리지 않는다.
      await tester.ensureVisible(_text('흑임자크림라떼'));
      await tester.tap(_text('흑임자크림라떼'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(MenuDetailSampleScreen), findsNothing);

      await _tap(tester, _text('복숭아요거트티'));
      expect(_cart(tester), 4);
      await _tap(tester, _label('수량 더하기'));
      await _required(tester);
      // 닫히는 동안 다시 눌러도 매장까지 닫히지 않는다.
      await tester.tap(find.byType(AppButton));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tap(find.byType(AppButton), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(MenuDetailSampleScreen), findsNothing);
      expect(find.byType(StoreSampleScreen), findsOneWidget);
      expect(_cart(tester), 6);
      // ← 로 나오면 그대로다.
      await _tap(tester, _text('복숭아요거트티'));
      expect(_cart(tester), 6);
      await tester.tap(_label('뒤로가기'));
      await tester.pumpAndSettle();
      expect(_cart(tester), 6);
    });

    testWidgets('낭독기가 옵션 이름 · 금액 · 상태를 함께 읽는다', (tester) async {
      final handle = tester.ensureSemantics();
      await _show(tester, const MenuDetailSampleScreen());
      await _tap(tester, _text('ICE').last);
      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp(r'^ICE\s*\+1,300원$'))),
        isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
      );
      handle.dispose();
    });

    testWidgets('동작 줄이기면 표시의 크기가 바뀌지 않는다', (tester) async {
      await _show(tester, const MenuDetailSampleScreen(), still: true);
      await tester.ensureVisible(_text('ICE').last);
      await tester.tap(_text('ICE').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      final marks = tester.widgetList<AnimatedScale>(
        find.descendant(
          of: find.byType(FadeMark),
          matching: find.byType(AnimatedScale),
        ),
      );
      expect(marks.every((m) => m.scale == 1), isTrue);
      await tester.pumpAndSettle();
    });
  });

  test('옵션이 없는 메뉴도 금액을 셈한다', () {
    final pick = SamplePick(const [])..count = 3;
    expect((pick.ready, pick.total(5000)), (true, 15000));
  });

  testWidgets('작은 폰에서 글자를 키워도 넘치지 않고 누르는 칸은 44 이상이다', (tester) async {
    for (final screen in const <Widget>[
      StoreInfoSampleScreen(),
      MenuDetailSampleScreen(),
    ]) {
      for (final text in [1.0, 2.0]) {
        await _show(tester, screen, size: const Size(320, 640), text: text);
        expect(tester.takeException(), isNull);
        final end = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        end.jumpTo(end.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final type in [Tappable, RadioOption<int>, CheckOption]) {
          for (final e in find.byType(type).evaluate()) {
            final box = e.size!;
            expect(box.height, greaterThanOrEqualTo(44), reason: '$e');
            expect(box.width, greaterThanOrEqualTo(44), reason: '$e');
          }
        }
      }
    }
  });
}
