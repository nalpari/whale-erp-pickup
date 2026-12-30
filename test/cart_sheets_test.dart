import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/option_list.dart';
import 'package:pickup/design/sample_cart.dart';
import 'package:pickup/design/sample_options.dart';
import 'package:pickup/design/screens/cart_screen.dart';
import 'package:pickup/design/screens/menu_detail_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_icon.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/input_box.dart';
import 'package:pickup/widgets/input_text.dart';
import 'package:pickup/widgets/layer_popup.dart';
import 'package:pickup/widgets/layer_sheet.dart';
import 'package:pickup/widgets/motion.dart';
import 'package:pickup/widgets/pay_box.dart';
import 'package:pickup/widgets/product_tiles.dart';
import 'package:pickup/widgets/select_box.dart';
import 'package:pickup/widgets/select_options.dart';

const _pickNote = '요청사항 없음';
const _noNotes = '저장된 요청사항이 없습니다.';
const _noInput = '입력된 요청사항이 없습니다.';
const _leave = '입력한 내용이 저장되지 않습니다. 나가시겠습니까?';

/// 장바구니를 다른 화면 위에 연다. 시트를 닫다가 장바구니까지 닫히면 드러난다.
Future<void> _show(
  WidgetTester tester, {
  List<SampleCartLine> lines = sampleCartLines,
  CartSheet? sheet,
  Size size = const Size(375, 812),
  double text = 1,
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
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(text)),
        child: app!,
      ),
      home: const Text('처음'),
    ),
  );
  appNav.push<void>(
    AppScreen.search,
    args: BackScope(
      screen: AppScreen.search,
      child: CartSampleScreen(lines: lines, sheet: sheet),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _text(String text) => find.byWidgetPredicate(
  (w) =>
      w is Text &&
      (w.data ?? w.textSpan!.toPlainText(includeSemanticsLabels: false))
              .replaceAll('\u2060', '') ==
          text,
);

Future<void> _tap(WidgetTester tester, Finder of) async {
  await tester.ensureVisible(of);
  await tester.pumpAndSettle();
  await tester.tap(of);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// 시트 위의 어두운 곳.
Future<void> _outside(WidgetTester tester) async {
  await tester.tapAt(const Offset(180, 20));
  await tester.pumpAndSettle();
}

OrderTile _tile(WidgetTester tester, int at) =>
    tester.widget<OrderTile>(find.byType(OrderTile).at(at));

int _pay(WidgetTester tester) =>
    tester.widget<PayButton>(find.byType(PayButton).last).amount;

AmountButton _change(WidgetTester tester) =>
    tester.widget<AmountButton>(find.byType(AmountButton));

String _note(WidgetTester tester) =>
    tester.widget<SelectBox>(find.byType(SelectBox).first).text;

Future<void> _openOption(WidgetTester tester, [int at = 0]) =>
    _tap(tester, _text('옵션변경').at(at));

Future<void> _openNotes(WidgetTester tester) =>
    _tap(tester, find.byType(SelectBox).first);

Finder _in(Finder of) =>
    find.descendant(of: find.byType(LayerSheet), matching: of);

void main() {
  setUp(() => appNav.builder = (_, args) => args! as Widget);

  test('예시 줄의 옵션 이름과 금액은 메뉴상세의 옵션과 같다', () {
    for (final line in sampleCartLines.where((l) => l.options.isNotEmpty)) {
      final pick = SamplePick.from(sampleOptionSets, line.options);
      expect(pick.picked, line.options);
      expect(pick.ready, isTrue);
      expect(pick.total(line.price), lineTotal(line, 1));
    }
  });

  group('지도', () {
    testWidgets('시안의 크기로 열리고 점포명은 장바구니의 점포와 같다', (tester) async {
      await _show(tester, size: const Size(375, 883));
      await _tap(tester, _text('지도보기'));
      final sheet = tester.getRect(find.byType(SheetBase));
      expect(sheet, const Rect.fromLTWH(0, 140, 375, 743));
      final map = tester.getRect(
        find.byWidgetPredicate(
          (w) => w is Image && '${w.image}'.contains('map_sheet'),
        ),
      );
      expect(map, const Rect.fromLTWH(12, 161, 351, 710));
      final pin = tester.getRect(
        find.byWidgetPredicate((w) => w is AppIcon && w.name == 'map_pin'),
      );
      // 시안의 핀은 지도 왼쪽에서 190.5, 위에서 264 다.
      expect(pin.left - map.left, closeTo(190.5, 0.1));
      expect(pin.top - map.top, closeTo(264, 0.1));
      final name = _text(sampleCartStore.name).last;
      expect(tester.getCenter(name).dx, closeTo(pin.center.dx, 0.1));
      expect(tester.getCenter(name).dy, closeTo(pin.top - 8 - 19, 0.6));
    });

    testWidgets('뒤로가기 · 바깥 · 끌기로 지도만 닫힌다', (tester) async {
      for (final close in [
        _back,
        _outside,
        (WidgetTester t) async {
          await t.fling(find.byType(SheetBase), const Offset(0, 400), 1500);
          await t.pumpAndSettle();
        },
      ]) {
        await _show(tester, sheet: CartSheet.map);
        expect(find.byType(SheetBase), findsOneWidget);
        await close(tester);
        expect(find.byType(SheetBase), findsNothing);
        expect(find.byType(CartSampleScreen), findsOneWidget);
      }
    });
  });

  group('옵션변경', () {
    testWidgets('메뉴상세와 같은 옵션 부품이고 담긴 옵션이 선택된 채로 열린다', (tester) async {
      await _show(tester);
      await _openOption(tester);
      expect(_in(find.byType(OptionList)), findsOneWidget);
      expect(_in(_text('복숭아 아이스티')), findsOneWidget);
      expect(_in(_text('6,000원')), findsOneWidget);
      expect(
        [
          for (final r in tester.widgetList<RadioOption<int>>(
            find.byType(RadioOption<int>),
          ))
            if (r.value == r.groupValue) r.label,
          for (final c in tester.widgetList<CheckOption>(
            _in(find.byType(CheckOption)),
          ))
            if (c.value) c.label,
        ],
        ['ICE', '특대', '샷 추가'],
      );
      for (final amount in ['+1,300원', '+0원', '+300원', '+8,000원', '+500원']) {
        expect(_in(_text(amount)), findsWidgets, reason: amount);
      }
      expect(_change(tester).amount, 15600);
      expect(tester.getSize(find.byType(AmountButton)), const Size(327, 52));

      await _show(tester);
      appNav.push<void>(AppScreen.search, args: const MenuDetailSampleScreen());
      await tester.pumpAndSettle();
      expect(find.byType(OptionList), findsOneWidget);
    });

    testWidgets('[변경하기]는 그 줄의 옵션 · 총가격 · 결제 금액을 바꾼다', (tester) async {
      await _show(tester);
      _tile(tester, 0).onPlus!();
      await tester.pumpAndSettle();
      expect(_pay(tester), 15600 * 2 + 13300);
      await _openOption(tester);
      // 줄 수량은 곱하지 않는다.
      expect(_change(tester).amount, 15600);
      // 샷 추가는 0 으로 내려 뺀다.
      await _tap(tester, find.bySemanticsLabel('샷 추가 빼기'));
      expect(_change(tester).amount, 7600);
      await _tap(tester, _in(_text('오크밀크로 변경')));
      expect(_change(tester).amount, 8100);
      // 닫히는 동안 다시 눌러도 장바구니는 그대로 있다.
      _change(tester).onTap!();
      _change(tester).onTap!();
      await tester.pumpAndSettle();
      expect(find.byType(LayerSheet), findsNothing);
      expect(find.byType(CartSampleScreen), findsOneWidget);
      expect(_tile(tester, 0).options, [
        ('ICE', '+1,300원'),
        ('특대', '+300원'),
        ('오크밀크로 변경', '+500원'),
      ]);
      expect((_tile(tester, 0).count, _tile(tester, 0).total), (2, 16200));
      expect(_tile(tester, 2).total, 7300);
      expect(_pay(tester), 16200 + 13300);
    });

    testWidgets('그냥 닫으면 바뀌지 않는다', (tester) async {
      await _show(tester);
      final before = _tile(tester, 0).options;
      for (final close in [
        _back,
        _outside,
        (WidgetTester t) async {
          await t.flingFrom(const Offset(187, 180), const Offset(0, 500), 2000);
          await t.pumpAndSettle();
        },
      ]) {
        await _openOption(tester);
        await _tap(tester, _in(_text('연하게')));
        await close(tester);
        expect(find.byType(LayerSheet), findsNothing);
        expect(_tile(tester, 0).options, before);
        expect(_pay(tester), 28900);
      }
      // 다시 열면 담긴 옵션에서 시작한다.
      await _openOption(tester);
      expect(_change(tester).amount, 15600);
    });

    testWidgets('필수 묶음이 비면 [변경하기]가 꺼진다', (tester) async {
      const line = (
        name: '복숭아 아이스티',
        price: 6000,
        original: null,
        options: <SamplePicked>[(name: 'ICE', price: 1300, count: null)],
        count: 1,
      );
      await _show(tester, lines: const [line], sheet: CartSheet.option);
      expect(_change(tester).onTap, isNull);
      await tester.tap(find.byType(AmountButton));
      await tester.pumpAndSettle();
      expect(find.byType(LayerSheet), findsOneWidget);
      await _tap(tester, _in(_text('보통')));
      expect(_change(tester).onTap, isNotNull);
    });

    testWidgets('메뉴와 옵션이 같아지면 한 줄로 합치고 20 을 넘으면 알린다', (tester) async {
      for (final many in [false, true]) {
        await _show(tester);
        if (many) {
          for (var i = 1; i < 20; i++) {
            _tile(tester, 2).onPlus!();
            await tester.pump();
          }
          await tester.pumpAndSettle();
        }
        await _openOption(tester);
        await _tap(tester, _in(_text('샷 추가')));
        await _tap(tester, _in(_text('보통')));
        await _tap(tester, find.byType(AmountButton));
        expect(find.byType(OrderTile), findsNWidgets(2));
        expect(_tile(tester, 0).count, many ? 20 : 2);
        expect(_tile(tester, 0).options, [('ICE', '+1,300원'), ('보통', '+0원')]);
        expect(_pay(tester), 7300 * (many ? 20 : 2) + 6000);
        expect(
          _text('한 메뉴는 최대 20개까지 담을 수 있습니다.'),
          many ? findsOneWidget : findsNothing,
        );
      }
    });

    testWidgets('같은 옵션이라도 수량이 다르면 다른 줄이다', (tester) async {
      await _show(
        tester,
        lines: [sampleCartLines.first, sampleCartLines.first],
      );
      await _openOption(tester);
      await _tap(tester, find.bySemanticsLabel('샷 추가 더하기'));
      expect(_change(tester).amount, 15600);
      await _tap(tester, find.byType(AmountButton));
      expect(find.byType(OrderTile), findsNWidgets(2));
      expect(_tile(tester, 0).options.last.$1, '샷 추가 2');
    });
  });

  group('요청사항', () {
    testWidgets('누르면 칸에 들어가고 다시 열면 그 줄이 선택돼 있다', (tester) async {
      await _show(tester);
      expect(_note(tester), _pickNote);
      await _openNotes(tester);
      final tops = [
        for (final n in sampleNotes) tester.getTopLeft(_text(n)).dy,
      ];
      expect(tops, [...tops]..sort());
      expect(_text('※최근 사용한 요청사항이 5개까지 표시됩니다.'), findsOneWidget);
      await _tap(tester, _text(sampleNotes[1]));
      expect(find.byType(LayerSheet), findsNothing);
      expect(_note(tester), sampleNotes[1]);
      await _openNotes(tester);
      expect(
        [
          for (final t in tester.widgetList<Tappable>(
            _in(find.byType(Tappable)),
          ))
            if (t.selected != null) t.selected,
        ],
        // 맨 위는 「요청사항 없음」이다.
        [false, false, true, false],
      );
      expect(
        tester.widget<Text>(_in(_text(sampleNotes[1]))).style!.color,
        AppColors.primary,
      );
      await _back(tester);
      expect(_note(tester), sampleNotes[1]);
      expect(find.byType(CartSampleScreen), findsOneWidget);
    });

    testWidgets('[삭제]는 묻지 않고 바로 없애고 모두 없으면 안내가 나온다', (tester) async {
      await _show(tester);
      await _openNotes(tester);
      await _tap(tester, _text(sampleNotes[0]));
      await _openNotes(tester);
      for (var i = 3; i > 0; i--) {
        expect(_in(_text('삭제')), findsNWidgets(i));
        expect(_text(_noNotes), findsNothing);
        await _tap(tester, _in(_text('삭제')).first);
        expect(find.byType(LayerPopup), findsNothing);
      }
      expect(_text(_noNotes), findsOneWidget);
      expect(_text('+ 직접입력'), findsOneWidget);
      await _back(tester);
      // 칸에 넣은 글은 그대로 있고, 다시 열어도 목록은 비어 있다.
      expect(_note(tester), sampleNotes[0]);
      await _openNotes(tester);
      expect(_text(_noNotes), findsOneWidget);
    });

    testWidgets('직접 입력은 80자까지고 비우고 [입력]하면 알린다', (tester) async {
      await _show(tester, sheet: CartSheet.write);
      expect(find.byType(LayerSheet), findsNWidgets(2));
      expect(_text('0/80'), findsOneWidget);
      InputNote alert() => tester.widget<InputNote>(find.byType(InputNote));
      expect(
        tester.widget<InputBox>(find.byType(InputBox)).hint,
        '요청사항 (80자까지)',
      );
      expect(alert().visible, isFalse);
      for (final blank in ['', '   ']) {
        await tester.enterText(find.byType(TextField), blank);
        await _tap(tester, _text('입력'));
        expect((alert().text, alert().visible), (_noInput, true));
        expect(find.byType(LayerSheet), findsNWidgets(2));
      }
      await tester.enterText(find.byType(TextField), '가' * 100);
      await tester.pumpAndSettle();
      expect(alert().visible, isFalse);
      expect(_text('80/80'), findsOneWidget);
      // 두 시트를 모두 닫고 칸에 한 줄로 줄여 넣는다. 목록에는 넣지 않는다.
      await _tap(tester, _text('입력'));
      expect(find.byType(LayerSheet), findsNothing);
      expect(find.byType(CartSampleScreen), findsOneWidget);
      expect(_note(tester), '가' * 80);
      expect(tester.getSize(find.byType(SelectBox).first).height, 52);
      await _openNotes(tester);
      expect(_in(_text('삭제')), findsNWidgets(3));
    });

    testWidgets('[취소]는 직접 입력만 닫고, 뒤로가기는 쓴 글이 있으면 묻는다', (tester) async {
      await _show(tester);
      await _openNotes(tester);
      Future<void> write(String text) async {
        await _tap(tester, _text('+ 직접입력'));
        await tester.enterText(find.byType(TextField), text);
        await tester.pumpAndSettle();
      }

      await write('물은 따로 주세요');
      await _tap(tester, _text('취소'));
      expect(find.byType(LayerSheet), findsOneWidget);
      expect(find.byType(InputBox), findsNothing);

      await write('');
      await _back(tester);
      expect(find.byType(LayerSheet), findsOneWidget);

      for (final close in [_back, _outside]) {
        await write('물은 따로 주세요');
        await close(tester);
        expect(_text(_leave), findsOneWidget);
        await _tap(tester, _text('계속 입력'));
        expect(_text('9/80'), findsOneWidget);
        await close(tester);
        await _tap(tester, _text('나가기'));
        expect(find.byType(InputBox), findsNothing);
        expect(find.byType(LayerSheet), findsOneWidget);
      }
      await _back(tester);
      expect(_note(tester), _pickNote);
    });

    testWidgets('키보드가 올라와도 입력 칸과 두 버튼이 보인다', (tester) async {
      for (final (size, text, keyboard) in const [
        (Size(375, 812), 1.0, 336.0),
        (Size(320, 640), 1.0, 260.0),
        (Size(320, 640), 2.0, 260.0),
      ]) {
        tester.view.resetViewInsets();
        await _show(tester, sheet: CartSheet.write, size: size, text: text);
        await tester.showKeyboard(find.byType(TextField));
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final top = size.height - keyboard;
        for (final name in ['취소', '입력']) {
          final button = tester.getRect(
            find.ancestor(of: _text(name), matching: find.byType(AppButton)),
          );
          expect(button.bottom, top - 16);
          expect(_text(name).hitTestable(), findsOneWidget);
        }
        // 커서가 있는 첫 줄이 버튼 위에 보인다.
        final field = tester.getRect(find.byType(InputBox));
        expect(field.top, greaterThan(0));
        expect(field.top + 40, lessThan(top - 16 - 52));
        if (text == 1 && size.height == 812) {
          expect(field.bottom, lessThan(top - 16 - 52));
        }
      }
    });
  });

  testWidgets('작은 폰에서 글자를 키워도 넘치지 않고 버튼은 늘 보인다', (tester) async {
    for (final sheet in CartSheet.values) {
      for (final text in [1.0, 2.0]) {
        await _show(
          tester,
          sheet: sheet,
          size: const Size(320, 568),
          text: text,
        );
        expect(tester.takeException(), isNull, reason: '$sheet $text');
        for (final type in [Tappable, CheckOption, RadioOption<int>]) {
          for (final e in _in(find.byType(type)).evaluate()) {
            expect(e.size!.height, greaterThanOrEqualTo(44), reason: '$e');
          }
        }
        final button = switch (sheet) {
          CartSheet.map => null,
          CartSheet.option => _text('변경하기'),
          CartSheet.note => _text('+ 직접입력'),
          CartSheet.write => _text('입력'),
        };
        if (button != null) expect(button.hitTestable(), findsOneWidget);
      }
    }
  });
}
