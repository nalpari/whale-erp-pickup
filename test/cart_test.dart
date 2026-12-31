import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pickup/api/api_client.dart';
import 'package:pickup/cart/cart_models.dart';
import 'package:pickup/cart/cart_state.dart';
import 'package:pickup/cart/payment_window.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/store/store_map_sheet.dart';
import 'package:pickup/widgets/choice_box.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';

typedef J = Map<String, Object?>;

/// 보낸 요청(「메서드 경로」)과 그 본문.
final _calls = <String>[];
final _bodies = <Object?>[];

/// 경로마다 돌려줄 값. 함수면 요청 본문을 받아 응답을 만든다. ApiException 꼴은 (상태, 본문)이다.
late Map<String, Object? Function(Object? body)> _routes;

/// 경로마다 답을 늦출 시간.
final _delays = <String, Duration>{};

/// HTML 로 답하는 경로(점검 화면처럼 200 인데 JSON 이 아님).
final _html = <String>{};

void _useApi() {
  api = ApiClient(
    'http://t',
    client: MockClient((req) async {
      final key = '${req.method} ${req.url.path}';
      _calls.add(key);
      final body = req.body.isEmpty ? null : jsonDecode(req.body);
      _bodies.add(body);
      if (_delays[key] case final d?) await Future<void>.delayed(d);
      if (_html.contains(key)) {
        return http.Response('<html>maintenance</html>', 200);
      }
      final route = _routes[key];
      if (route == null) return http.Response('{}', 404);
      final res = route(body);
      // 본문 없는 답(주문 버리기 · 요청사항 삭제의 204).
      if (res == null) return http.Response('', 204);
      if (res case (final int status, final Object? err)) {
        return http.Response.bytes(utf8.encode(jsonEncode(err)), status);
      }
      return http.Response.bytes(utf8.encode(jsonEncode(res)), 200);
    }),
  );
}

J _line(
  int? id,
  int productId,
  String name, {
  int quantity = 1,
  int price = 4000,
  List<J> options = const [],
  List<String> issues = const [],
}) => {
  'cartItemId': id,
  'productId': productId,
  'productName': name,
  'quantity': quantity,
  'priceAmount': price,
  'listPriceAmount': null,
  'options': options,
  'lineAmount': issues.isEmpty ? price * quantity : null,
  'issues': issues,
};

J _cart(int? storeId, List<J> lines, {List<String> notices = const []}) => {
  'storeId': storeId,
  'lines': lines,
  'totalAmount': lines.any((l) => l['lineAmount'] == null)
      ? null
      : lines.fold<int>(0, (s, l) => s + (l['lineAmount']! as int)),
  'notices': [
    for (final n in notices) {'code': 'X', 'message': n},
  ],
};

/// 기기 장바구니를 서버가 받은 그대로 값을 매겨 돌려준다.
J _checked(Object? body) {
  final b = body! as Map<String, dynamic>;
  final lines = b['lines'] as List;
  return _cart(b['storeId'] as int?, [
    for (final l in lines)
      _line(
        null,
        l['productId'] as int,
        l['productName'] as String,
        quantity: l['quantity'] as int,
        options: [
          for (final o in l['options'] as List)
            {...o as Map<String, dynamic>, 'addedAmount': 0},
        ],
      ),
  ]);
}

Future<AddOutcome> _add(
  int productId, {
  int storeId = 7,
  int quantity = 1,
  List<CartOption> options = const [],
  bool replace = false,
}) => cart.add(
  storeId: storeId,
  productId: productId,
  productName: '메뉴$productId',
  quantity: quantity,
  options: options,
  replaceOtherStore: replace,
);

Future<J?> _device() async {
  final raw = (await SharedPreferences.getInstance()).getString('cart.device');
  return raw == null ? null : jsonDecode(raw) as J;
}

void main() {
  setUp(() {
    _calls.clear();
    _bodies.clear();
    _delays.clear();
    _html.clear();
    _routes = {'POST /pickup/cart/check': _checked};
    _useApi();
  });

  group('비회원 장바구니(기기)', () {
    test('같은 메뉴 · 같은 옵션이면 합치고 위로 올리며, 20을 넘으면 20까지만 담고 알린다', () async {
      const shot = CartOption(productOptionId: 5, optionName: '샷', quantity: 2);
      await _add(1, quantity: 3, options: [shot]);
      await _add(2);
      var out = await _add(1, quantity: 4, options: [shot]);
      expect(out.notices, isEmpty);
      expect(cart.value.lines.map((l) => (l.productId, l.quantity)), [
        (1, 7),
        (2, 1),
      ]);
      // 옵션 수량이 다르면 다른 줄이다.
      await _add(
        1,
        options: [
          const CartOption(productOptionId: 5, optionName: '샷', quantity: 1),
        ],
      );
      expect(cart.value.lines, hasLength(3));
      out = await _add(2, quantity: 20);
      expect(out.notices, [cappedMessage]);
      expect(cart.value.lines.first.quantity, 20);
      expect(cart.count, 20 + 1 + 7);
      // 가격은 기기에 저장하지 않고 서버에 물어 채운다.
      expect(cart.value.totalAmount, isNotNull);
      final saved = await _device();
      expect(saved!['storeId'], 7);
      expect((saved['lines']! as List).first, isNot(contains('priceAmount')));
    });

    test('20줄이면 새 줄은 담지 않고, 합쳐지는 담기는 된다', () async {
      for (var i = 1; i <= maxCartLines; i++) {
        await _add(i);
      }
      await expectLater(
        _add(99),
        throwsA(
          isA<ApiException>()
              .having((e) => e.message, 'message', fullMessage)
              .having((e) => e.code, 'code', 'CART_FULL'),
        ),
      );
      await _add(3);
      expect(cart.value.lines, hasLength(maxCartLines));
    });

    test('다른 점포 메뉴가 있으면 묻고, [담기]면 앞의 메뉴를 모두 지우고 담는다', () async {
      await _add(1);
      final asked = await _add(2, storeId: 8);
      expect(asked.otherStore, isTrue);
      expect(cart.value.storeId, 7);
      await _add(2, storeId: 8, replace: true);
      expect(cart.value.storeId, 8);
      expect(cart.value.lines.map((l) => l.productId), [2]);
    });

    test('열면 서버가 정리한 줄로 기기 장바구니를 다시 저장하고 알림을 준다', () async {
      await _add(1);
      await _add(2);
      _routes['POST /pickup/cart/check'] = (body) => _cart(
        7,
        [_line(null, 2, '메뉴2')],
        notices: ['판매하지 않는 메뉴를 장바구니에서 뺐습니다. 메뉴1'],
      );
      final opened = await cart.open();
      expect(opened.notices, ['판매하지 않는 메뉴를 장바구니에서 뺐습니다. 메뉴1']);
      expect(((await _device())!['lines']! as List), hasLength(1));
      // 서버는 한 번만 알린다 — 다시 열면 알림이 없다.
      _routes['POST /pickup/cart/check'] = _checked;
      expect((await cart.open()).notices, isEmpty);
    });

    test('수량 · 옵션 · 삭제는 화면에 보인 줄을 메뉴 · 옵션으로 찾아 고친다', () async {
      const one = CartOption(productOptionId: 5, optionName: '샷', quantity: 1);
      const two = CartOption(productOptionId: 5, optionName: '샷', quantity: 2);
      await _add(1, options: [one], quantity: 15);
      await _add(2);
      final shown = (await cart.open()).lines;
      // 화면을 연 뒤 다른 곳에서 새 줄을 담아 순서가 밀려도 보인 줄을 고친다.
      await _add(3);
      await cart.changeQuantity(shown.first, 3);
      expect(cart.value.lines.map((l) => (l.productId, l.quantity)), [
        (3, 1),
        (2, 3),
        (1, 15),
      ]);
      // 옵션을 바꿔 다른 줄과 같아지면 합치고 20까지만 담는다.
      await _add(1, options: [two], quantity: 10);
      final merged = await cart.changeOptions(
        cart.value.lines.firstWhere(
          (l) => l.productId == 1 && l.options.single.quantity == 1,
        ),
        const [two],
      );
      expect(merged.notices, [cappedMessage]);
      expect(
        cart.value.lines.where((l) => l.productId == 1).map((l) => l.quantity),
        [20],
      );
      await cart.remove(cart.value.lines.firstWhere((l) => l.productId == 3));
      expect(cart.value.lines.map((l) => l.productId), [2, 1]);
      // 이미 없어진 줄이면 아무것도 바꾸지 않는다.
      await cart.remove(
        const CartLine(
          productId: 9,
          productName: '메뉴9',
          quantity: 1,
          options: [],
        ),
      );
      expect(cart.value.lines.map((l) => l.productId), [2, 1]);
    });

    test('겹쳐 부른 열기 · 담기는 차례로 처리해 담은 줄이 덮이지 않는다', () async {
      await _add(1);
      final opening = cart.open();
      final adding = _add(2);
      await Future.wait([opening, adding]);
      expect(cart.value.lines.map((l) => l.productId), [2, 1]);
      expect(((await _device())!['lines']! as List), hasLength(2));
    });

    test('마지막으로 바꾼 지 7일이 지난 기기 장바구니는 삭제한다', () async {
      SharedPreferences.setMockInitialValues({
        'cart.device': jsonEncode({
          'storeId': 7,
          'lines': [
            {
              'productId': 1,
              'productName': '메뉴1',
              'quantity': 1,
              'options': [],
            },
          ],
          'updatedAt': DateTime.now()
              .subtract(const Duration(days: 8))
              .toIso8601String(),
        }),
      });
      expect((await cart.open()).isEmpty, isTrue);
      expect(await _device(), isNull);
      expect(_calls, isEmpty);
    });
  });

  group('회원 장바구니(서버)', () {
    setUp(() async {
      await cart.memberChanged(member: true);
      _calls.clear();
    });

    test('담기는 서버에 보내고, 다른 점포면 묻는다', () async {
      _routes['POST /pickup/me/cart/items'] = (body) =>
          (body! as Map)['replaceOtherStore'] == true
          ? _cart(8, [_line(3, 2, '메뉴2')])
          : (
              409,
              {
                'code': 'CART_OTHER_STORE',
                'message': otherStoreMessage,
                'cartStoreId': 7,
              },
            );
      expect((await _add(2, storeId: 8)).otherStore, isTrue);
      await _add(2, storeId: 8, replace: true);
      expect(cart.value.storeId, 8);
      expect(_bodies.last, containsPair('replaceOtherStore', true));
    });

    test('서버가 막은 문구를 그대로 올린다', () async {
      _routes['POST /pickup/me/cart/items'] = (_) =>
          (409, {'code': 'CART_FULL', 'message': fullMessage});
      await expectLater(
        _add(2),
        throwsA(isA<ApiException>().having((e) => e.message, 'm', fullMessage)),
      );
    });

    test('수량 · 옵션 · 삭제는 줄 번호로 보낸다', () async {
      _routes['GET /pickup/me/cart'] = (_) => _cart(7, [_line(11, 1, '메뉴1')]);
      _routes['PATCH /pickup/me/cart/items/11'] = (_) =>
          _cart(7, [_line(11, 1, '메뉴1', quantity: 2)]);
      _routes['PUT /pickup/me/cart/items/11/options'] = (_) =>
          _cart(7, [_line(11, 1, '메뉴1', quantity: 2)]);
      _routes['DELETE /pickup/me/cart/items/11'] = (_) => _cart(null, []);
      final line = (await cart.open()).lines.single;
      expect((await cart.changeQuantity(line, 2)).count, 2);
      await cart.changeOptions(line, const [
        CartOption(productOptionId: 5, optionName: '샷', quantity: 1),
      ]);
      expect(_bodies.last, {
        'options': [
          {'productOptionId': 5, 'quantity': 1},
        ],
      });
      expect((await cart.remove(line)).isEmpty, isTrue);
      expect(cart.count, 0);
    });
  });

  group('로그인 · 로그아웃', () {
    test('로그인하면 기기 장바구니를 서버로 옮기고, 옮긴 뒤에만 기기에서 삭제한다', () async {
      await _add(1, quantity: 2);
      _routes['PUT /pickup/me/cart'] = (_) => (503, {'message': 'x'});
      await cart.memberChanged(member: true);
      // 옮기지 못하면 유지하고 장바구니를 열 때 다시 옮긴다.
      expect(await _device(), isNotNull);
      _routes['PUT /pickup/me/cart'] = (body) => _cart(
        7,
        [_line(21, 1, '메뉴1', quantity: 2)],
        notices: ['이전에 담아 둔 장바구니는 삭제되고, 지금 담은 메뉴로 바뀌었습니다.'],
      ); // wording-check-ignore 명세 원문
      _routes['GET /pickup/me/cart'] = (_) =>
          _cart(7, [_line(21, 1, '메뉴1', quantity: 2)]);
      final opened = await cart.open();
      expect(_bodies[_calls.lastIndexOf('PUT /pickup/me/cart')], {
        'storeId': 7,
        'lines': [
          {'productId': 1, 'productName': '메뉴1', 'quantity': 2, 'options': []},
        ],
      });
      expect(opened.notices, hasLength(1));
      expect(await _device(), isNull);
      expect(cart.count, 2);
    });

    test('옮기기가 잠깐인 실패면 기기 장바구니를 유지하고, 서버가 거절하면 버린다', () async {
      _routes['GET /pickup/me/cart'] = (_) => _cart(null, []);
      await _add(1);
      _routes['PUT /pickup/me/cart'] = (_) => (429, {'message': '잠시 뒤에'});
      await cart.memberChanged(member: true);
      expect(await _device(), isNotNull);
      // 점검 화면(200 HTML) · 앞단의 403(코드 없음)은 서버로 옮기지 못한 것이라 유지한다.
      _html.add('PUT /pickup/me/cart');
      await expectLater(cart.open(), throwsA(isA<ApiException>()));
      expect(await _device(), isNotNull);
      _html.clear();
      _routes['PUT /pickup/me/cart'] = (_) => (403, {'message': 'Forbidden'});
      await expectLater(cart.open(), throwsA(isA<ApiException>()));
      expect(await _device(), isNotNull);
      // 서버가 오류 코드를 붙여 거절하면 버린다.
      _routes['PUT /pickup/me/cart'] = (_) =>
          (409, {'code': 'X', 'message': '처리하지 못했습니다.'});
      await cart.open();
      expect(await _device(), isNull);
    });

    test('옮기지 못한 채 담으면 먼저 옮긴 뒤 담는다', () async {
      await _add(1);
      _routes['PUT /pickup/me/cart'] = (_) => (503, {'message': 'x'});
      await cart.memberChanged(member: true);
      _routes['PUT /pickup/me/cart'] = (_) => _cart(7, [_line(21, 1, '메뉴1')]);
      _routes['POST /pickup/me/cart/items'] = (_) =>
          _cart(7, [_line(22, 2, '메뉴2'), _line(21, 1, '메뉴1')]);
      _calls.clear();
      await _add(2);
      expect(_calls, ['PUT /pickup/me/cart', 'POST /pickup/me/cart/items']);
      expect(cart.count, 2);
    });

    test('로그아웃하면 빈 장바구니로 시작한다', () async {
      await _add(1);
      await cart.memberChanged(member: true);
      await cart.memberChanged(member: false);
      expect(cart.count, 0);
      expect(await _device(), isNull);
    });
  });

  group('화면', () {
    Future<void> openCart(WidgetTester tester, {bool guest = false}) async {
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(guest ? guestApp() : memberApp());
      await tester.pumpAndSettle();
      appNav.push<void>(AppScreen.cart);
      await tester.pumpAndSettle();
    }

    final info = <String, Object? Function(Object?)>{
      'GET /pickup/stores/7/info': (_) => <String, Object?>{
        'storeId': 7,
        'name': '테스트 강남점',
        'address': '서울 강남구 1',
        'latitude': 37.5,
        'longitude': 127.0,
        'phone': null,
        'businessHours': <Object>[],
        'breakTimes': {'weekday': null, 'weekend': null},
        'introduction': null,
        'notice': null,
        'amenities': <Object>[],
        'snsUrl': null,
      },
    };

    testWidgets('담은 메뉴 · 수량 바꾸기 · 필수옵션 미선택 · 마지막 줄을 지우면 빈 장바구니', (
      tester,
    ) async {
      var lines = [
        _line(11, 1, '아메리카노', quantity: 1),
        _line(
          12,
          2,
          '라떼',
          options: [
            {
              'productOptionId': 5,
              'optionName': '샷',
              'quantity': 2,
              'addedAmount': 500,
            },
          ],
          issues: ['OPTION_INVALID'],
        ),
      ];
      // 화살표 함수 뒤의 캐스케이드는 그 함수 안으로 들어가므로 한 줄씩 넣는다.
      _routes.addAll(info);
      // 서버는 정리한 것을 한 번만 알린다(앱을 시작할 때 숫자를 받으며 받은 알림도 장바구니를 열 때 보인다).
      var told = false;
      _routes['GET /pickup/me/cart'] = (_) {
        final notices = told ? <String>[] : ['아이스 옵션을 삭제했습니다.'];
        told = true;
        return _cart(7, lines, notices: notices);
      };
      _routes['PATCH /pickup/me/cart/items/11'] = (_) {
        lines = [_line(11, 1, '아메리카노', quantity: 2), lines[1]];
        return _cart(7, lines);
      };
      _routes['DELETE /pickup/me/cart/items/11'] = (_) {
        lines = [lines[1]];
        return _cart(7, lines);
      };
      _routes['DELETE /pickup/me/cart/items/12'] = (_) => _cart(null, []);
      await openCart(tester);
      // 열 때 정리한 것을 알린다.
      expect(find.text('아이스 옵션을 삭제했습니다.'), findsOneWidget);
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      expect(find.text('테스트 강남점'), findsOneWidget);
      expect(find.text('테이크아웃'), findsOneWidget);
      expect(find.text('필수옵션 미선택'), findsOneWidget);
      expect(find.text('샷 2'), findsOneWidget);
      expect(find.text('+500원'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(RegExp('더하기|늘리기|\\+')).first);
      await tester.pumpAndSettle();
      expect(_calls, contains('PATCH /pickup/me/cart/items/11'));
      expect(find.text('8,000원'), findsWidgets);

      await tester.tap(find.text('삭제').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('삭제').first);
      await tester.pumpAndSettle();
      expect(find.text('장바구니에 담은 메뉴가 없습니다.'), findsOneWidget);
      expect(find.text('점포 둘러보기'), findsOneWidget);
    });

    testWidgets('[지도보기]는 앱 안 점포 지도 창을 연다', (tester) async {
      final pages = <Uri>[];
      final before = storeMapView;
      addTearDown(() => storeMapView = before);
      storeMapView =
          (page, {required onReady, required onFail, required onGone}) {
            pages.add(page);
            return const SizedBox();
          };
      _routes.addAll(info);
      _routes['GET /pickup/me/cart'] = (_) => _cart(7, [_line(11, 1, '아메리카노')]);
      await openCart(tester);
      await tester.tap(find.text('지도보기'));
      await tester.pumpAndSettle();
      // 카카오맵 앱이 아니라 그 점포의 지도 페이지를 띄운 창이다
      expect(pages, [Uri.parse('http://t/pickup/stores/7/map')]);
      expect(find.text(mapOpenKakaoText), findsOneWidget);
    });

    testWidgets('보는 사이 다른 곳에서 담으면 새 줄을 보이고, 누른 줄을 줄 번호로 고친다', (tester) async {
      var lines = [_line(11, 1, '아메리카노')];
      _routes.addAll(info);
      _routes['GET /pickup/me/cart'] = (_) => _cart(7, lines);
      _routes['POST /pickup/me/cart/items'] = (_) {
        lines = [_line(12, 2, '라떼'), ...lines];
        return _cart(7, lines);
      };
      _routes['DELETE /pickup/me/cart/items/11'] = (_) {
        lines = [lines.first];
        return _cart(7, lines);
      };
      await openCart(tester);
      // [메뉴추가]로 점포에 가서 담고 돌아온 것과 같다.
      await tester.runAsync(() => _add(2));
      await tester.pumpAndSettle();
      expect(find.text('라떼'), findsOneWidget);
      // 아래 줄(아메리카노)의 [삭제]는 11번 줄을 지운다.
      await tester.tap(find.text('삭제').last);
      await tester.pumpAndSettle();
      expect(_calls, contains('DELETE /pickup/me/cart/items/11'));
      expect(find.text('아메리카노'), findsNothing);
      expect(find.text('라떼'), findsOneWidget);
    });

    testWidgets('비회원이 고치는 동안 서버 답이 늦어도 목록을 그대로 보인다', (tester) async {
      await tester.runAsync(() async {
        await _add(1, quantity: 1);
        await _add(2);
      });
      _routes.addAll(info);
      await openCart(tester, guest: true);
      expect(find.text('메뉴1'), findsOneWidget);
      _delays['POST /pickup/cart/check'] = const Duration(milliseconds: 500);
      await tester.tap(find.bySemanticsLabel(RegExp('더하기')).last);
      await tester.pump(const Duration(milliseconds: 250));
      // 답을 기다리는 동안에도 연결 실패 안내 대신 앞의 목록이 보인다.
      expect(find.text(ApiClient.offlineMessage), findsNothing);
      expect(find.text('메뉴1'), findsOneWidget);
      // 늦춘 답이 모두 오게 시간을 넘긴다.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('메뉴1'), findsOneWidget);
      _delays.clear();
    });

    testWidgets('다른 점포로 바꿔 담을 때 서버가 빨리 답해도 메뉴 상세를 닫는다', (tester) async {
      var replaced = false;
      _routes['GET /pickup/stores/8/menus/5'] = (_) => <String, Object?>{
        'name': '말차라떼',
        'description': null,
        'imageUrl': null,
        'badges': <Object>[],
        'priceAmount': 5000,
        'listPriceAmount': null,
        'isSoldOut': false,
        'isOpen': true,
        'optionSets': <Object>[],
      };
      _routes['POST /pickup/me/cart/items'] = (body) {
        if ((body! as Map)['replaceOtherStore'] != true) {
          return (
            409,
            {'code': 'CART_OTHER_STORE', 'message': otherStoreMessage},
          );
        }
        replaced = true;
        return _cart(8, [_line(31, 5, '말차라떼', price: 5000)]);
      };
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(memberApp());
      await tester.pumpAndSettle();
      appNav.push<void>(AppScreen.menuDetail, args: (storeId: 8, productId: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5,000원 장바구니 담기'));
      await tester.pumpAndSettle();
      expect(find.text(otherStoreMessage), findsOneWidget);
      // 확인창이 닫히는 움직임(약 200ms) 중에 답이 오게 한다. 시계를 한 프레임씩 넘긴다.
      _delays['POST /pickup/me/cart/items'] = const Duration(milliseconds: 60);
      await tester.tap(find.text('담기'));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(replaced, isTrue);
      // 확인창이 닫히는 동안 답이 와도 메뉴 상세는 닫힌다.
      expect(find.text('5,000원 장바구니 담기'), findsNothing);
    });
  });
  group('결제하기', () {
    Future<void> openCart(WidgetTester tester, {bool guest = false}) async {
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(guest ? guestApp() : memberApp());
      await tester.pumpAndSettle();
      appNav.push<void>(AppScreen.cart);
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, String text) async {
      final f = find.text(text).last;
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    J check({
      List<String> issues = const [],
      int min = 0,
      List<String> lineIssues = const [],
    }) => {
      'isOrderable': issues.isEmpty && lineIssues.isEmpty,
      'issues': issues,
      'minPickupMinutes': min,
      'paymentAmount': 4000,
      'lines': [
        {'productId': 1, 'issues': lineIssues, 'lineAmount': 4000},
      ],
    };

    setUp(() {
      _routes['GET /pickup/me/cart'] = (_) => _cart(7, [_line(11, 1, '아메리카노')]);
    });

    testWidgets('픽업시간 · 결제수단을 선택하지 않았으면 알리고, 통과하면 취소 제한에 동의를 받는다', (
      tester,
    ) async {
      _routes['POST /pickup/me/orders/check'] = (_) => check();
      await openCart(tester);
      // 처음에는 아무것도 선택돼 있지 않다.
      await tap(tester, '결제하기');
      expect(find.text('예상 픽업시간이 선택되지 않았습니다.'), findsOneWidget);
      await tap(tester, '확인');
      for (final t in ['지금', '5분', '10분', '15분', '20분', '30분']) {
        expect(find.text(t), findsOneWidget);
      }
      await tap(tester, '5분');
      await tap(tester, '결제하기');
      expect(find.text('결제수단이 선택되지 않았습니다.'), findsOneWidget);
      await tap(tester, '확인');
      await tap(tester, '카카오페이');
      await tap(tester, '결제하기');
      expect(_bodies[_calls.lastIndexOf('POST /pickup/me/orders/check')], {
        'storeId': 7,
        'pickupMinutes': 5,
        'requestNote': null,
        'lines': [
          {
            'productId': 1,
            'quantity': 1,
            'options': <Object>[],
            'shownLineAmount': 4000,
          },
        ],
      });
      expect(find.text('점포가 접수하면 앱에서 취소할 수 없습니다'), findsOneWidget);
      // 동의하면 주문을 만들고 결제창을 연다(결제 흐름은 아래 「결제」 묶음).
      _routes['POST /pickup/me/orders'] = (_) => {
        'orderId': 77,
        'paymentAmount': 4000,
      };
      _routes['POST /pickup/me/orders/77/payments'] = (_) => {
        'fields': {'P_MID': 'INIpayTest'},
      };
      await tap(tester, '동의하고 결제');
      expect(_calls, contains('POST /pickup/me/orders'));
      expect(find.text('결제창'), findsOneWidget);
    });

    testWidgets('결제 전 확인에 걸리면 모두 한 번에 알리고, 짧아진 픽업시간은 풀고 줄에 표시한다', (
      tester,
    ) async {
      _routes['POST /pickup/me/orders/check'] = (_) => check(
        issues: ['PICKUP_MINUTES_UNAVAILABLE'],
        min: 10,
        lineIssues: ['SOLD_OUT'],
      );
      await openCart(tester);
      await tap(tester, '5분');
      await tap(tester, '신용/체크카드');
      await tap(tester, '결제하기');
      expect(
        find.text(
          '일시품절된 메뉴가 있습니다.\n선택한 예상 픽업시간은 지금 고를 수 없습니다.',
        ), // wording-check-ignore 명세 원문
        findsOneWidget,
      );
      await tap(tester, '확인');
      // 점포의 도착 최소 시간(10분) 이상만 보인다.
      expect(find.text('지금'), findsNothing);
      expect(find.text('5분'), findsNothing);
      expect(find.text('10분'), findsOneWidget);
      // 줄은 한 번에 다 그려져 화면 밖이어도 찾는다.
      expect(find.text('일시품절'), findsOneWidget);
      // 다시 누르면 픽업시간부터 묻는다.
      await tap(tester, '결제하기');
      expect(find.text('예상 픽업시간이 선택되지 않았습니다.'), findsOneWidget);
    });

    testWidgets('걸린 뒤 장바구니를 다시 열지 못해도 확인 결과는 알리고, 모르는 까닭이면 기본 문구다', (
      tester,
    ) async {
      var opens = 0;
      _routes['GET /pickup/me/cart'] = (_) => ++opens > 2
          ? (503, {'message': 'x'})
          : _cart(7, [_line(11, 1, '아메리카노')]);
      _routes['POST /pickup/me/orders/check'] = (_) =>
          check(lineIssues: ['PRODUCT_UNAVAILABLE']);
      await openCart(tester);
      await tap(tester, '10분');
      await tap(tester, '네이버페이');
      await tap(tester, '결제하기');
      expect(find.text('지금 주문할 수 없는 메뉴가 있습니다.'), findsOneWidget);
      await tap(tester, '확인');
      _routes['POST /pickup/me/orders/check'] = (_) =>
          check(issues: ['NEW_REASON']);
      await tap(tester, '결제하기');
      expect(find.text(ApiClient.failMessage), findsOneWidget);
    });

    testWidgets('1,000원 미만이면 [결제하기]를 끄고 기준 금액을 알린다', (tester) async {
      _routes['GET /pickup/me/cart'] = (_) =>
          _cart(7, [_line(11, 1, '시럽', price: 800)]);
      await openCart(tester);
      expect(find.text('1,000원 이상부터 결제할 수 있습니다.'), findsOneWidget);
      await tap(tester, '지금');
      await tap(tester, '카카오페이');
      await tap(tester, '결제하기');
      expect(_calls, isNot(contains('POST /pickup/me/orders/check')));
      expect(find.text('예상 픽업시간이 선택되지 않았습니다.'), findsNothing);
    });

    testWidgets('선택한 픽업시간 · 결제수단은 장바구니를 나갔다 와도 유지되고, 점포가 바뀌면 비운다', (
      tester,
    ) async {
      await openCart(tester);
      await tap(tester, '10분');
      await tap(tester, '카카오페이');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      appNav.push<void>(AppScreen.cart);
      await tester.pumpAndSettle();
      bool selected(String t) =>
          tester.widget<ChoiceBox>(find.widgetWithText(ChoiceBox, t)).selected;
      expect(selected('10분'), isTrue);
      expect(cart.choice.method?.code, 'KAKAO_PAY');
      // 다른 점포 장바구니가 되면 비운다.
      _routes['POST /pickup/me/cart/items'] = (_) =>
          _cart(8, [_line(31, 5, '말차라떼', price: 5000)]);
      await tester.runAsync(() => _add(5, storeId: 8, replace: true));
      await tester.pumpAndSettle();
      expect(cart.choice.minutes, isNull);
      expect(cart.choice.method, isNull);
    });

    testWidgets('로그인하며 장바구니를 옮기는 동안은 불러오는 중이고, 옮기지 못하면 다시 불러오기를 보이고 결제하지 않는다', (
      tester,
    ) async {
      await tester.runAsync(() => _add(1, storeId: 7));
      _routes['GET /pickup/stores/7/info'] = (_) => <String, Object?>{
        'storeId': 7,
        'name': '테스트 강남점',
        'address': null,
        'latitude': null,
        'longitude': null,
        'phone': null,
        'businessHours': <Object>[],
        'breakTimes': {'weekday': null, 'weekend': null},
        'introduction': null,
        'notice': null,
        'amenities': <Object>[],
        'snsUrl': null,
      };
      await openCart(tester, guest: true);
      expect(find.text('메뉴1'), findsOneWidget);
      // 로그인(회원 바뀜)과 같다. 옮기기는 늦게 오다가 503 으로 실패한다.
      _delays['PUT /pickup/me/cart'] = const Duration(milliseconds: 500);
      _routes['PUT /pickup/me/cart'] = (_) => (503, {'message': 'x'});
      _routes['GET /pickup/me/cart'] = (_) =>
          _cart(9, [_line(41, 9, '다른 점포 메뉴')]);
      final changing = cart.memberChanged(member: true);
      await tester.pump(const Duration(milliseconds: 100));
      // 옮기는 동안 빈 장바구니나 다른 점포 장바구니가 보이지 않는다.
      expect(find.text('장바구니에 담은 메뉴가 없습니다.'), findsNothing);
      expect(find.text('다른 점포 메뉴'), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() => changing);
      await tester.pumpAndSettle();
      expect(cart.unmoved, isTrue);
      expect(find.text('다른 점포 메뉴'), findsNothing);
      expect(find.text('결제하기'), findsNothing);
      expect(find.text('다시 불러오기'), findsOneWidget);
      // 다시 불러오면 옮기고 보인다.
      _delays.clear();
      _routes['PUT /pickup/me/cart'] = (_) => _cart(7, [_line(21, 1, '메뉴1')]);
      _routes['GET /pickup/me/cart'] = (_) => _cart(7, [_line(21, 1, '메뉴1')]);
      await tester.tap(find.text('다시 불러오기'));
      await tester.pumpAndSettle();
      expect(cart.unmoved, isFalse);
      expect(find.text('메뉴1'), findsOneWidget);
      expect(find.text('결제하기'), findsOneWidget);
    });

    testWidgets('점포 정보의 도착 최소 시간으로 장바구니를 열 때부터 그 이상만 보인다', (tester) async {
      _routes['GET /pickup/stores/7/info'] = (_) => <String, Object?>{
        'storeId': 7,
        'name': '테스트 강남점',
        'address': null,
        'latitude': null,
        'longitude': null,
        'phone': null,
        'businessHours': <Object>[],
        'breakTimes': {'weekday': null, 'weekend': null},
        'introduction': null,
        'notice': null,
        'amenities': <Object>[],
        'snsUrl': null,
        'minPickupMinutes': 10,
      };
      await openCart(tester);
      expect(find.text('지금'), findsNothing);
      expect(find.text('5분'), findsNothing);
      expect(find.text('10분'), findsOneWidget);
      expect(find.text('30분'), findsOneWidget);
    });

    testWidgets('장바구니 화면이 둘 열려 있어도 뒤에서 바꾼 선택을 앞 화면이 보이고 보낸다', (tester) async {
      _routes['POST /pickup/me/orders/check'] = (_) => check();
      await openCart(tester);
      await tap(tester, '5분');
      await tap(tester, '카카오페이');
      // [메뉴추가] → [장바구니 보기]처럼 장바구니를 하나 더 연다.
      appNav.push<void>(AppScreen.cart);
      await tester.pumpAndSettle();
      await tap(tester, '20분');
      await tap(tester, '토스페이');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      bool selected(String t) => tester
          .widget<ChoiceBox>(find.widgetWithText(ChoiceBox, t).last)
          .selected;
      expect(selected('20분'), isTrue);
      expect(selected('5분'), isFalse);
      await tap(tester, '결제하기');
      final body =
          _bodies[_calls.lastIndexOf('POST /pickup/me/orders/check')]! as Map;
      expect(body['pickupMinutes'], 20);
    });

    testWidgets('비회원은 [결제하기]를 누르면 로그인 화면을 연다', (tester) async {
      await tester.runAsync(() => _add(1, storeId: 7));
      _routes['GET /pickup/stores/7/info'] = (_) => <String, Object?>{
        'storeId': 7,
        'name': '테스트 강남점',
        'address': null,
        'latitude': null,
        'longitude': null,
        'phone': null,
        'businessHours': <Object>[],
        'breakTimes': {'weekday': null, 'weekend': null},
        'introduction': null,
        'notice': null,
        'amenities': <Object>[],
        'snsUrl': null,
      };
      await openCart(tester, guest: true);
      await tap(tester, '지금');
      await tap(tester, '토스페이');
      await tap(tester, '결제하기');
      expect(_calls, isNot(contains('POST /pickup/me/orders/check')));
      expect(find.text('로그인'), findsWidgets);
    });

    testWidgets('요청사항은 처음에 「요청사항 없음」이고, 최근 목록에서 선택 · [삭제] · 다시 없음으로 되돌린다', (
      tester,
    ) async {
      _routes['GET /pickup/me/request-notes'] = (_) => {
        'items': [
          {'requestNoteId': 3, 'note': '얼음 적게'},
          {'requestNoteId': 2, 'note': '연하게'},
        ],
      };
      _routes['DELETE /pickup/me/request-notes/2'] = (_) => null;
      await openCart(tester);
      await tap(tester, '요청사항 없음');
      expect(find.text('얼음 적게'), findsOneWidget);
      // 시트 맨 위 「요청사항 없음」에는 [삭제]가 없다(장바구니 메뉴 줄 1 + 최근 목록 2).
      expect(find.text('삭제'), findsNWidgets(3));
      await tester.tap(find.text('삭제').last);
      await tester.pumpAndSettle();
      expect(_calls, contains('DELETE /pickup/me/request-notes/2'));
      await tap(tester, '얼음 적게');
      expect(find.text('얼음 적게'), findsOneWidget);
      expect(find.text('요청사항 없음'), findsNothing);
      // 다시 열어 「요청사항 없음」을 누르면 비운다.
      await tap(tester, '얼음 적게');
      await tap(tester, '요청사항 없음');
      expect(find.text('얼음 적게'), findsNothing);
      expect(find.text('요청사항 없음'), findsOneWidget);
    });
  });
  group('결제', () {
    late void Function() returned;
    late void Function(String) failed;

    setUp(() {
      final before = paymentWindow;
      paymentWindow = (fields, {required onReturned, required onFailed}) {
        returned = onReturned;
        failed = onFailed;
        return Center(child: Text('결제창 ${fields['P_MID']}'));
      };
      addTearDown(() => paymentWindow = before);
      _routes['GET /pickup/me/cart'] = (_) =>
          _cart(7, [_line(11, 1, '아메리카노', quantity: 3)]);
      _routes['GET /pickup/stores/7/info'] = (_) => <String, Object?>{
        'storeId': 7,
        'name': '테스트 강남점',
        'address': null,
        'latitude': null,
        'longitude': null,
        'phone': null,
        'businessHours': <Object>[],
        'breakTimes': {'weekday': null, 'weekend': null},
        'introduction': null,
        'notice': null,
        'amenities': <Object>[],
        'snsUrl': null,
      };
      _routes['POST /pickup/me/orders/check'] = (_) => {
        'isOrderable': true,
        'issues': <String>[],
        'minPickupMinutes': 5,
        'paymentAmount': 12000,
        'lines': [
          {'productId': 1, 'issues': <String>[], 'lineAmount': 12000},
        ],
      };
      _routes['POST /pickup/me/orders'] = (_) => {
        'orderId': 77,
        'paymentAmount': 12000,
      };
      _routes['POST /pickup/me/orders/77/payments'] = (_) => {
        'fields': {'P_MID': 'INIpayTest'},
      };
      _routes['POST /pickup/me/orders/77/abandon'] = (_) => null;
    });

    Future<void> pay(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(memberApp());
      await tester.pumpAndSettle();
      appNav.push<void>(AppScreen.cart);
      await tester.pumpAndSettle();
      for (final t in ['10분', '카카오페이', '결제하기', '동의하고 결제']) {
        final f = find.text(t).last;
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }
      expect(find.text('결제창 INIpayTest'), findsOneWidget);
      expect(_bodies[_calls.indexOf('POST /pickup/me/orders/77/payments')], {
        'method': 'KAKAO_PAY',
      });
    }

    testWidgets('승인되면 이동 기록을 비우고 주문완료를 보이며 장바구니를 비운다', (tester) async {
      var asked = 0;
      _routes['GET /pickup/me/orders/77/payment'] = (_) => ++asked < 2
          ? {'status': 'CONFIRMING'}
          : {
              'status': 'PAID',
              'order': {
                'orderId': 77,
                'orderNumber': 'P2612310001',
                'pickupNumber': 23,
                'arrivalAt': '2026-12-31T03:10:00.000Z',
              },
            };
      await pay(tester);
      // 결제창이 떠 있는 동안 뒤로가기는 막는다(NAV-08).
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('결제를 처리하고 있습니다.'), findsOneWidget);
      await tester.pumpAndSettle();
      returned();
      await tester.pump();
      expect(find.text('결제를 확인하고 있습니다.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('주문이 완료되었습니다'), findsOneWidget);
      expect(find.text('#23'), findsOneWidget);
      expect(find.text('테스트 강남점'), findsOneWidget);
      expect(find.text('아메리카노 외 2건'), findsOneWidget);
      expect(find.text('12,000원'), findsOneWidget);
      expect(cart.count, 0);
      // 뒤로가기는 장바구니 · 결제로 돌아가지 않고 홈이다.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('주문이 완료되었습니다'), findsNothing);
      expect(find.text('홈'), findsWidgets);
    });

    testWidgets('실패하면 PG 문구를 보이고, [다른 수단으로 결제]는 알림 없이 장바구니 결제수단으로 간다', (
      tester,
    ) async {
      _routes['GET /pickup/me/orders/77/payment'] = (_) => {
        'status': 'FAILED',
        'code': '01',
        'message': '한도 초과(현대카드)',
      };
      await pay(tester);
      returned();
      await tester.pumpAndSettle();
      expect(find.text('결제에 실패했습니다'), findsOneWidget);
      expect(find.text('한도 초과(현대카드)'), findsOneWidget);
      expect(find.text('다시 시도'), findsOneWidget);
      await tester.tap(find.text('다른 수단으로 결제'));
      await tester.pumpAndSettle();
      // 알림 없이 장바구니의 결제수단 영역으로 옮기고 선택을 푼다.
      expect(find.text('결제수단이 선택되지 않았습니다.'), findsNothing);
      expect(find.text('결제하기'), findsOneWidget);
      expect(cart.choice.method, isNull);
    });

    testWidgets('승인 직전 확인에서 막히면 [주문 취소]만 있고, 누르면 주문을 버리고 장바구니로 간다', (
      tester,
    ) async {
      _routes['GET /pickup/me/orders/77/payment'] = (_) => {
        'status': 'FAILED',
        'code': 'SOLD_OUT',
        'message': '일시품절된 메뉴가 있습니다.',
      };
      _routes['POST /pickup/me/orders/77/abandon'] = (_) => null;
      await pay(tester);
      returned();
      await tester.pumpAndSettle();
      expect(find.text('다시 시도'), findsNothing);
      expect(find.text('다른 수단으로 결제'), findsNothing);
      await tester.tap(find.text('주문 취소'));
      await tester.pumpAndSettle();
      expect(_calls, contains('POST /pickup/me/orders/77/abandon'));
      expect(find.text('결제하기'), findsOneWidget);
    });

    testWidgets('결제창을 불러오지 못하면 실패로 알리고 [다시 시도]는 새 결제창을 연다', (tester) async {
      await pay(tester);
      failed('결제창을 불러오지 못했습니다.');
      await tester.pumpAndSettle();
      expect(find.text('결제에 실패했습니다'), findsOneWidget);
      expect(find.text('결제창을 불러오지 못했습니다.'), findsOneWidget);
      // 실패에서 뒤로가기는 장바구니다.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('결제하기'), findsOneWidget);
    });

    testWidgets('결제창 열기가 409 면 결과를 다시 묻고, 결제 기록이 없으면(404) 실패로 알린다', (
      tester,
    ) async {
      _routes['POST /pickup/me/orders/77/payments'] = (_) =>
          (409, {'code': 'PAYMENT_UNCONFIRMED', 'message': '확인 중인 결제가 있습니다.'});
      _routes['GET /pickup/me/orders/77/payment'] = (_) =>
          (404, {'code': 'PAYMENT_NOT_FOUND', 'message': '결제 내역이 없습니다.'});
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(memberApp());
      await tester.pumpAndSettle();
      appNav.push<void>(AppScreen.cart);
      await tester.pumpAndSettle();
      for (final t in ['10분', '카카오페이', '결제하기', '동의하고 결제']) {
        final f = find.text(t).last;
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }
      expect(_calls, contains('GET /pickup/me/orders/77/payment'));
      expect(find.text('결제에 실패했습니다'), findsOneWidget);
      expect(find.text('결제 내역이 없습니다.'), findsOneWidget);
    });

    testWidgets('1분이 지나도 결과를 모르면 다시 결제하게 하지 않고 주문내역 · 홈을 보인다', (tester) async {
      _routes['GET /pickup/me/orders/77/payment'] = (_) => {
        'status': 'CONFIRMING',
      };
      await pay(tester);
      returned();
      for (var i = 0; i < 35; i++) {
        await tester.pump(const Duration(seconds: 2));
      }
      await tester.pumpAndSettle();
      expect(find.text('결제 결과를 아직 확인하지 못했습니다.'), findsOneWidget);
      expect(find.text('다시 시도'), findsNothing);
      expect(find.text('주문내역'), findsWidgets);
    });

    testWidgets('결과를 묻는 응답이 느려도 1분이 지나면 멈춘다', (tester) async {
      _routes['GET /pickup/me/orders/77/payment'] = (_) => {
        'status': 'CONFIRMING',
      };
      await pay(tester);
      _delays['GET /pickup/me/orders/77/payment'] = const Duration(seconds: 14);
      returned();
      for (var i = 0; i < 31; i++) {
        await tester.pump(const Duration(seconds: 2));
      }
      await tester.pumpAndSettle();
      expect(find.text('결제 결과를 아직 확인하지 못했습니다.'), findsOneWidget);
      // 늦은 응답이 모두 오게 시간을 넘긴다.
      await tester.pump(const Duration(seconds: 20));
      _delays.clear();
    });

    testWidgets('같은 주문이 다른 결제로 이미 결제됐으면 실패로 보이지 않고 주문내역에서 보게 한다', (
      tester,
    ) async {
      _routes['GET /pickup/me/orders/77/payment'] = (_) => {
        'status': 'FAILED',
        'code': 'ORDER_ALREADY_PAID',
        'message': '이미 결제된 주문입니다.',
      };
      await pay(tester);
      returned();
      await tester.pumpAndSettle();
      expect(find.text('결제에 실패했습니다'), findsNothing);
      expect(find.text('주문 취소'), findsNothing);
      expect(find.text('결제 결과를 아직 확인하지 못했습니다.'), findsOneWidget);
    });

    testWidgets(
      '결제창을 닫으면 한 번 묻고, 끝나지 않았으면 새 주문으로 이어지는 버튼 없이 다시 시도 · 주문 취소만 보인다',
      (tester) async {
        _routes['GET /pickup/me/orders/77/payment'] = (_) => {
          'status': 'CONFIRMING',
        };
        await pay(tester);
        await tester.tap(find.bySemanticsLabel('결제창 닫기'));
        await tester.pumpAndSettle();
        expect(find.text('결제를 마치지 않았습니다'), findsOneWidget);
        expect(find.text('다시 시도'), findsOneWidget);
        expect(find.text('다른 수단으로 결제'), findsNothing);
        expect(find.text('주문 취소'), findsOneWidget);
      },
    );

    testWidgets('결제창을 연 뒤의 결과 조회 404 는 실패로 보지 않고 다시 묻는다', (tester) async {
      var asked = 0;
      _routes['GET /pickup/me/orders/77/payment'] = (_) => ++asked < 2
          ? (404, {'code': 'PAYMENT_NOT_FOUND', 'message': '결제 내역이 없습니다.'})
          : {
              'status': 'PAID',
              'order': {
                'orderId': 77,
                'orderNumber': 'P2612310001',
                'pickupNumber': 7,
                'arrivalAt': '2026-12-31T03:10:00.000Z',
              },
            };
      await pay(tester);
      returned();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('결제에 실패했습니다'), findsNothing);
      expect(find.text('#7'), findsOneWidget);
    });

    testWidgets('결과를 모르는 화면에서 [다시 확인]으로 다시 묻는다', (tester) async {
      var paid = false;
      _routes['GET /pickup/me/orders/77/payment'] = (_) => !paid
          ? {'status': 'CONFIRMING'}
          : {
              'status': 'PAID',
              'order': {
                'orderId': 77,
                'orderNumber': 'P2612310001',
                'pickupNumber': 9,
                'arrivalAt': '2026-12-31T03:10:00.000Z',
              },
            };
      await pay(tester);
      returned();
      for (var i = 0; i < 32; i++) {
        await tester.pump(const Duration(seconds: 2));
      }
      await tester.pumpAndSettle();
      expect(find.text('결제 결과를 아직 확인하지 못했습니다.'), findsOneWidget);
      paid = true;
      await tester.tap(find.text('다시 확인'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('#9'), findsOneWidget);
    });

    testWidgets('장바구니로 가기 전에 주문을 버리고, 이미 결제됐으면(409) 결과를 다시 물어 주문완료로 보낸다', (
      tester,
    ) async {
      var paid = false;
      _routes['GET /pickup/me/orders/77/payment'] = (_) => !paid
          ? {'status': 'FAILED', 'code': 'NETWORK', 'message': '연결이 끊겼습니다.'}
          : {
              'status': 'PAID',
              'order': {
                'orderId': 77,
                'orderNumber': 'P2612310001',
                'pickupNumber': 11,
                'arrivalAt': '2026-12-31T03:10:00.000Z',
              },
            };
      _routes['POST /pickup/me/orders/77/abandon'] = (_) {
        paid = true;
        return (
          409,
          {'code': 'ORDER_ALREADY_PAID', 'message': '이미 결제된 주문입니다.'},
        );
      };
      await pay(tester);
      returned();
      await tester.pumpAndSettle();
      expect(find.text('결제에 실패했습니다'), findsOneWidget);
      await tester.tap(find.text('다른 수단으로 결제'));
      await tester.pumpAndSettle();
      expect(_calls, contains('POST /pickup/me/orders/77/abandon'));
      expect(find.text('#11'), findsOneWidget);
      expect(find.text('결제하기'), findsNothing);
    });

    testWidgets('「결제를 마치지 않았습니다」에서 뒤로가기는 주문을 버리고 장바구니로 간다', (tester) async {
      _routes['GET /pickup/me/orders/77/payment'] = (_) => {
        'status': 'CONFIRMING',
      };
      await pay(tester);
      await tester.tap(find.bySemanticsLabel('결제창 닫기'));
      await tester.pumpAndSettle();
      expect(find.text('결제를 마치지 않았습니다'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('결제를 처리하고 있습니다.'), findsNothing);
      expect(_calls, contains('POST /pickup/me/orders/77/abandon'));
      expect(find.text('결제하기'), findsOneWidget);
    });

    testWidgets('동의한 사이 바뀌어 주문을 만들지 못하면 확인 결과를 알린다', (tester) async {
      _routes['POST /pickup/me/orders'] = (_) => (
        409,
        {
          'code': 'ORDER_CHECK_FAILED',
          'message': '결제 전 확인에 걸렸습니다.',
          'check': {
            'isOrderable': false,
            'issues': ['STORE_NOT_ACCEPTING'],
            'minPickupMinutes': 5,
            'paymentAmount': 12000,
            'lines': [
              {'productId': 1, 'issues': <String>[], 'lineAmount': 12000},
            ],
          },
        },
      );
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(memberApp());
      await tester.pumpAndSettle();
      appNav.push<void>(AppScreen.cart);
      await tester.pumpAndSettle();
      for (final t in ['10분', '카카오페이', '결제하기', '동의하고 결제']) {
        final f = find.text(t).last;
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }
      expect(find.text('지금은 주문을 받지 않는 점포입니다.'), findsOneWidget);
      expect(_calls, isNot(contains('POST /pickup/me/orders/77/payments')));
    });
  });
}
