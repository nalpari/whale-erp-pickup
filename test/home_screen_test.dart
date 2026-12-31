import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pickup/api/api_client.dart';
import 'package:pickup/home/address_search_screen.dart';
import 'package:pickup/home/home_location.dart';
import 'package:pickup/home/location.dart';
import 'package:pickup/home/location_sheet.dart';
import 'package:pickup/member/demo_member_api.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/small_button.dart';
import 'package:pickup/widgets/store_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_location.dart';
import 'app.dart';

/// 서울시청 근처. 위도 0.009 ≈ 1km.
const _lat = 37.5665;
const _lng = 126.978;

Map<String, Object?> _store(
  int id,
  String name, {
  double? km,
  bool open = true,
  int orders = 0,
}) => {
  'storeId': id,
  'name': name,
  'latitude': km == null ? null : _lat + km * 0.009,
  'longitude': km == null ? null : _lng,
  'isOpen': open,
  'orderCount': orders,
  'favoriteCount': 0,
};

final _calls = <String>[];
var _stores = <Map<String, Object?>>[];
var _cardsFail = false;
var _hidden = <int>{};

/// 주소검색이 이만큼 먼저 실패한다.
var _addressFails = 0;

/// 점포 목록 응답을 잡아 두는 문. 부른 순간의 [_stores] 로 답한다.
Completer<void>? _storesGate;

/// 카드 응답을 잡아 두는 문.
Completer<void>? _cardsGate;

Future<void> _start(WidgetTester tester, {bool settle = true}) async {
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  _calls.clear();
  _addressFails = 0;
  api = ApiClient(
    'http://t',
    client: MockClient((req) async {
      final path = req.url.path;
      // 앱을 시작할 때 받는 장바구니 숫자는 세지 않는다.
      if (path.contains('/cart')) return http.Response('{}', 404);
      _calls.add(
        path == '/pickup/stores/cards'
            ? '$path?${req.url.queryParameters['ids']}'
            : req.method == 'POST'
            ? '$path ${req.body}'
            : path,
      );
      Object? body;
      switch (path) {
        case '/pickup/stores':
          final items = _stores;
          final gate = _storesGate;
          _storesGate = null;
          await gate?.future;
          body = {'items': items, 'total': items.length};
        case '/pickup/stores/cards':
          final gate = _cardsGate;
          _cardsGate = null;
          await gate?.future;
          if (_cardsFail) return http.Response('{}', 500);
          body = {
            'items': [
              for (final id in req.url.queryParameters['ids']!.split(','))
                if (!_hidden.contains(int.parse(id)))
                  {
                    'storeId': int.parse(id),
                    'address': '서울 중구 무교로 $id (무교동)',
                    'imageUrl': null,
                    'menuNames': ['아메리카노', '라떼', '쿠키', '요거트'],
                  },
            ],
          };
        case '/pickup/addresses/search' when _addressFails > 0:
          _addressFails--;
          return http.Response('{}', 500);
        case '/pickup/addresses/search' when req.body.contains('영건'):
          body = {'items': <Object>[], 'total': 0};
        case '/pickup/addresses/search' when req.body.contains('많은'):
          // 15건을 10건씩 나눠 준다.
          final page = (jsonDecode(req.body) as Map)['page'] as int;
          body = {
            'items': [
              for (var i = (page - 1) * 10 + 1; i <= min(page * 10, 15); i++)
                {
                  'zipCode': '0000$i',
                  'roadAddress': '많은로 $i',
                  'roadAddressBase': '많은로 $i',
                  'jibunAddress': '많은동 $i',
                  'buildingName': '많은건물$i',
                },
            ],
            'total': 15,
          };
        case '/pickup/addresses/search' when req.body.contains('없는'):
          body = {
            'items': [
              {
                'zipCode': '00000',
                'roadAddress': '없는로 1',
                'roadAddressBase': '없는로 1',
                'jibunAddress': '없는동 1',
                'buildingName': '없는건물',
              },
            ],
            'total': 1,
          };
        case '/pickup/addresses/search':
          body = {
            'items': [
              {
                'zipCode': '04520',
                'roadAddress': '서울특별시 중구 세종대로 110 (태평로1가)',
                'roadAddressBase': '서울특별시 중구 세종대로 110',
                'jibunAddress': '서울특별시 중구 태평로1가 31',
                'buildingName': '서울특별시청',
              },
            ],
            'total': 1,
          };
        case '/pickup/addresses/coordinates':
          if (req.body.contains('없는')) {
            return http.Response.bytes(
              utf8.encode(jsonEncode({'message': '이 주소의 위치를 찾지 못했습니다.'})),
              404,
            );
          }
          body = {'latitude': _lat, 'longitude': _lng};
      }
      return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
    }),
  );
  await tester.pumpWidget(guestApp());
  await tester.pump();
  appNav.goTab(AppScreen.home);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // 읽는 중이면 멈추지 않으므로 화면이 넘어갈 만큼만 그린다.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }
}

FakeLocation get _device => deviceLocation as FakeLocation;

/// 동의했고 권한이 있고 시청 앞에 있다.
Future<void> _allowed() async {
  SharedPreferences.setMockInitialValues({
    'location.agreed': true,
    'location.version': DemoMemberApi.termsVersion,
  });
  deviceLocation = FakeLocation(
    current: LocationPermission.whileInUse,
    position: (lat: _lat, lng: _lng),
  );
}

void main() {
  setUp(() {
    _cardsFail = false;
    _cardsGate = null;
    _hidden = {};
    _storesGate = null;
    _stores = [
      _store(1, '가까운점', km: 0.3, orders: 1),
      _store(2, '먼점', km: 6, orders: 99),
      _store(3, '중간점', km: 1.2, orders: 9, open: false),
    ];
  });

  testWidgets('위치가 없으면 묻지 않고, 주문많은 순 · 동 단위 주소로 모두 보인다', (tester) async {
    await _start(tester);
    expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
    expect(find.text('주문많은 순'), findsOneWidget);
    expect(_device.requests, 0);
    final names = [
      for (final t in tester.widgetList<Text>(find.textContaining('점')))
        if ((t.data ?? t.textSpan?.toPlainText()) case final d?
            when d.endsWith('점'))
          d,
    ];
    // 준비중인 중간점은 주문이 더 많아도 영업중 점포 뒤다.
    expect(names, ['먼점', '가까운점', '중간점']);
    expect(find.text(' 중구 무교동'), findsNothing);
    expect(find.textContaining('중구 무교동'), findsNWidgets(3));
    expect(find.text('준비중'), findsOneWidget);
  });

  testWidgets('동의 · 권한이 있으면 현재 위치로 5km 안을 가까운순, 거리 · 도보 시간', (tester) async {
    await _allowed();
    await _start(tester);
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(find.text('가까운 순'), findsOneWidget);
    expect(find.text('먼점'), findsNothing);
    expect(find.textContaining(RegExp(r'\d+m 도보 5분')), findsOneWidget);
    expect(find.textContaining('1.2km 도보 18분'), findsOneWidget);
    // 현재 위치 좌표는 서버로 보내지 않는다 — 카드는 점포 번호로만 받는다.
    // 읽는 동안 기준 위치 없는 목록(5km 거르기 없음)을 먼저 보여 세 곳의 카드를 받는다.
    expect(_calls, ['/pickup/stores', '/pickup/stores/cards?1,2,3']);
    expect(await LocationStore.records(), hasLength(1));
  });

  testWidgets('위치를 읽지 못하고 주소도 없으면 「현재 위치를 확인할 수 없습니다」', (tester) async {
    await _allowed();
    _device.position = null;
    await _start(tester);
    expect(find.text('현재 위치를 확인할 수 없습니다'), findsOneWidget);
    expect(find.text('먼점'), findsOneWidget);
  });

  testWidgets('위치를 읽지 못하면 마지막에 정한 주소를 쓴다', (tester) async {
    await _allowed();
    final p = await SharedPreferences.getInstance();
    await p.setString('place.address', '먼 주소');
    await p.setDouble('place.lat', _lat + 6 * 0.009);
    await p.setDouble('place.lng', _lng);
    _device.service = false;
    await _start(tester);
    expect(find.text('먼 주소'), findsOneWidget);
    expect(find.text('먼점'), findsOneWidget);
    expect(find.text('가까운점'), findsNothing);
  });

  testWidgets('빈 목록: 5km 안에 없으면 「주변 매장이 없습니다」, 영업중만 없으면 다른 문구', (tester) async {
    await _allowed();
    _stores = [_store(2, '먼점', km: 6)];
    await _start(tester);
    expect(find.text('주변 매장이 없습니다'), findsOneWidget);

    _stores = [_store(1, '닫힌점', km: 1, open: false)];
    await tester.tap(find.text('초기화'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('영업중'));
    await tester.pumpAndSettle();
    expect(find.text('영업중인 매장이 없습니다'), findsOneWidget);
  });

  testWidgets('정렬 바텀시트로 주문많은 순 · [초기화]로 기본값', (tester) async {
    await _allowed();
    await _start(tester);
    await tester.tap(find.text('가까운 순'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('주문많은 순'));
    await tester.pumpAndSettle();
    expect(find.text('주문많은 순'), findsOneWidget);
    // 주문이 더 많은 중간점도 준비중이라 영업중인 가까운점 뒤다.
    expect(
      tester.getTopLeft(find.text('가까운점')).dy,
      lessThan(tester.getTopLeft(find.text('중간점')).dy),
    );
    await tester.tap(find.text('초기화'));
    await tester.pumpAndSettle();
    expect(find.text('가까운 순'), findsOneWidget);
    expect(find.text('현재위치 사용 중'), findsOneWidget);
  });

  testWidgets('[현재 위치 사용]을 빠르게 두 번 눌러도 약관 · 권한 안내를 넘기지 않는다', (tester) async {
    await _start(tester);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('현재 위치 사용'));
    // 시트가 다 올라오도록 프레임을 나눠 300ms 그린다.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // 짧은 약관이면 [동의]가 같은 자리에 온다. 곧바로 다시 누른다.
    await tester.ensureVisible(find.text('동의'));
    await tester.pump();
    await tester.tap(find.text('동의'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('위치기반서비스 이용약관'), findsOneWidget);
    expect(await LocationStore.agreedVersion(), isNull);
    await tester.pump(LocationSheet.answerWait);
    await tester.tap(find.text('동의'));
    // 시트가 다 올라오도록 프레임을 나눠 300ms 그린다.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.text('계속'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('내 주변 매장을 찾기 위해 위치 정보가 필요합니다.'), findsOneWidget);
    expect(_device.requests, 0);
  });

  testWidgets('[현재 위치 사용]: 약관 동의 → 권한 사전 안내 → OS 팝업 → 현재 위치', (tester) async {
    await _start(tester);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    expect(find.text('선택한 위치에서 가까운 매장을 보여 줍니다.'), findsOneWidget);
    await tester.tap(find.text('현재 위치 사용'));
    await tester.pumpAndSettle();
    expect(find.text('위치기반서비스 이용약관'), findsOneWidget);
    await tester.ensureVisible(find.text('동의'));
    await tester.pumpAndSettle();
    await tester.pump(LocationSheet.answerWait);
    await tester.tap(find.text('동의'));
    await tester.pumpAndSettle();
    expect(find.text('내 주변 매장을 찾기 위해 위치 정보가 필요합니다.'), findsOneWidget);
    _device.position = (lat: _lat, lng: _lng);
    await tester.pump(LocationSheet.answerWait);
    await tester.tap(find.text('계속'));
    await tester.pumpAndSettle();
    expect(_device.requests, 1);
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(await LocationStore.agreedVersion(), isNotNull);
    expect(find.text('먼점'), findsNothing);
  });

  testWidgets('약관에 동의하지 않으면 권한을 묻지 않는다', (tester) async {
    await _start(tester);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('현재 위치 사용'));
    await tester.pumpAndSettle();
    await _closeSheet(tester);
    await tester.pumpAndSettle();
    expect(_device.requests, 0);
    expect(await LocationStore.agreedVersion(), isNull);
  });

  testWidgets('다시 묻지 못하는 거부면 설정 앱으로 안내한다', (tester) async {
    await _allowed();
    _device
      ..current = LocationPermission.deniedForever
      ..position = null;
    await _start(tester);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('현재 위치 사용'));
    await tester.pumpAndSettle();
    expect(find.text('위치 권한이 꺼져 있어 현재 위치를 쓸 수 없습니다.'), findsOneWidget);
    await tester.tap(find.text('설정 열기'));
    await tester.pumpAndSettle();
    expect(_device.settingsOpened, 1);
    expect(_device.requests, 0);
  });

  testWidgets('권한 창에서 거부하면(Android 첫 거부) 설정 앱으로 안내한다', (tester) async {
    await _allowed();
    _device
      ..current = LocationPermission.denied
      ..afterRequest = LocationPermission.denied
      ..position = null;
    await _start(tester);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('현재 위치 사용'));
    await tester.pumpAndSettle();
    await tester.pump(LocationSheet.answerWait);
    await tester.tap(find.text('계속'));
    await tester.pumpAndSettle();
    expect(_device.requests, 1);
    expect(find.text('위치 권한이 꺼져 있어 현재 위치를 쓸 수 없습니다.'), findsOneWidget);
    await tester.tap(find.text('설정 열기'));
    await tester.pumpAndSettle();
    expect(_device.settingsOpened, 1);
  });

  testWidgets('동의를 철회하면 확인자료를 파기하고 현재 위치를 쓰지 않는다', (tester) async {
    await _allowed();
    await _start(tester);
    await tester.tap(find.text('현재위치 사용 중'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('위치기반서비스 동의 철회'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('철회'));
    await tester.pumpAndSettle();
    expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
    expect(await LocationStore.records(), isEmpty);
    expect(await LocationStore.agreedVersion(), isNull);
  });

  testWidgets('점포 카드는 메뉴 이름을 3개까지 보인다', (tester) async {
    _stores = [_store(1, '가까운점', km: 1)];
    await _start(tester);
    expect(find.text('아메리카노, 라떼, 쿠키'), findsOneWidget);
  });

  testWidgets('너비 320 에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    _stores = [_store(1, '가까운점', km: 1)];
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _start(tester);
    tester.view
      ..physicalSize = const Size(960, 1920)
      ..devicePixelRatio = 3;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('정렬 시트의 가까운순을 빠르게 두 번 눌러도 [현재 위치 사용]이 눌리지 않는다', (tester) async {
    await _start(tester);
    await tester.tap(find.text('주문많은 순'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('가까운 순'));
    // 시트가 다 올라오도록 프레임을 나눠 300ms 그린다.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // 기기에서는 같은 자리에 올라온 [현재 위치 사용]을 곧바로 다시 누른다.
    await tester.tap(find.text('현재 위치 사용'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('위치기반서비스 이용약관'), findsNothing);
    await tester.pump(LocationSheet.answerWait);
    await tester.tap(find.text('현재 위치 사용'));
    await tester.pumpAndSettle();
    expect(find.text('위치기반서비스 이용약관'), findsOneWidget);
  });

  for (final paused in [true, false]) {
    testWidgets('정렬 시트의 가까운순 자리를 빠르게 두 번 눌러도 위치 설정의 작은 버튼이 눌리지 않는다'
        '(동의, ${paused ? '일시 중지' : '기준 위치 없음'}, 저장한 주소 없음)', (tester) async {
      await _allowed();
      SharedPreferences.setMockInitialValues({
        'location.agreed': true,
        'location.version': DemoMemberApi.termsVersion,
        'location.paused': paused,
      });
      // 일시 중지가 아니면 현재 위치를 읽지 못해 기준 위치가 없다.
      _device.position = null;
      await _start(tester);
      await tester.tap(find.text('주문많은 순'));
      await tester.pumpAndSettle();
      // 글자 앞쪽을 누른다(기기에서 재현한 자리).
      final row = tester.getRect(find.text('가까운 순'));
      final spot = Offset(row.left + 40, row.center.dy);
      await tester.tapAt(spot);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      // 그 자리에 [다시 켜기] 또는 [일시 중지]가 올라와 있다.
      expect(
        tester
            .getRect(
              find.ancestor(
                of: find.text(paused ? '다시 켜기' : '일시 중지'),
                matching: find.byType(SmallButton),
              ),
            )
            .contains(spot),
        isTrue,
      );
      final reads = _device.reads;
      await tester.tapAt(spot);
      await tester.pumpAndSettle();
      expect(find.text('위치 설정'), findsOneWidget);
      expect(_device.reads, reads);
      expect(await LocationStore.paused(), paused);
    });
  }

  testWidgets('위치 없이 가까운순을 선택하면 위치 설정 바텀시트를 연다', (tester) async {
    await _start(tester);
    await tester.tap(find.text('주문많은 순'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('가까운 순'));
    await tester.pumpAndSettle();
    expect(find.text('위치 설정'), findsOneWidget);
    await _closeSheet(tester);
    await tester.pumpAndSettle();
    // 정하지 않고 닫으면 정렬은 그대로다.
    expect(find.text('주문많은 순'), findsOneWidget);
  });

  testWidgets('주소검색: 2글자부터 입력을 멈춘 뒤 부르고, 선택한 주소가 기준 위치가 된다', (tester) async {
    await _start(tester);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('주소 검색'));
    await tester.pumpAndSettle();
    expect(find.text('주소검색'), findsOneWidget);
    expect(find.bySemanticsLabel('뒤로가기'), findsNothing);

    await tester.enterText(find.byType(TextField), '세');
    await tester.pump(AddressSearchScreen.debounce * 2);
    await tester.enterText(find.byType(TextField), '세종');
    await tester.pump(AddressSearchScreen.debounce ~/ 2);
    await tester.enterText(find.byType(TextField), '세종대로');
    await tester.pump(AddressSearchScreen.debounce);
    await tester.pumpAndSettle();
    expect(_calls.where((c) => c.contains('search')), [
      '/pickup/addresses/search {"keyword":"세종대로","page":1}',
    ]);
    await tester.tap(find.text('서울특별시청'));
    await tester.pumpAndSettle();
    expect(find.text('서울특별시 중구 세종대로 110 (태평로1가)'), findsOneWidget);
    expect(find.text('가까운 순'), findsOneWidget);
    expect(find.text('먼점'), findsNothing);
    expect(
      (await LocationStore.savedAddress())?.address,
      '서울특별시 중구 세종대로 110 (태평로1가)',
    );
  });

  Future<void> openAddressSearch(WidgetTester tester) async {
    await _start(tester);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('주소 검색'));
    await tester.pumpAndSettle();
  }

  testWidgets('주소검색: 글자를 바꾸면 기다리는 동안 앞 검색 결과를 보이지 않는다', (tester) async {
    await openAddressSearch(tester);
    await tester.enterText(find.byType(TextField), '세종대로');
    await tester.pump(AddressSearchScreen.debounce);
    await tester.pumpAndSettle();
    expect(find.text('서울특별시청'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '없는로');
    await tester.pump();
    expect(find.text('서울특별시청'), findsNothing);
    await tester.pump(AddressSearchScreen.debounce);
    await tester.pumpAndSettle();
    expect(find.text('없는건물'), findsOneWidget);
  });

  testWidgets('주소검색: 결과가 없으면 0건과 빈 화면을 보인다', (tester) async {
    await openAddressSearch(tester);
    await tester.enterText(find.byType(TextField), '영건로');
    await tester.pump(AddressSearchScreen.debounce);
    await tester.pumpAndSettle();
    expect(find.text('검색 결과 0건', findRichText: true), findsOneWidget);
    expect(find.text('검색결과가 없습니다'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('주소검색: 불러오지 못하면 [다시 시도]로 다시 부른다', (tester) async {
    await openAddressSearch(tester);
    _addressFails = 1;
    await tester.enterText(find.byType(TextField), '세종대로');
    await tester.pump(AddressSearchScreen.debounce);
    await tester.pumpAndSettle();
    expect(find.text('서울특별시청'), findsNothing);
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('서울특별시청'), findsOneWidget);
  });

  testWidgets('주소검색: 불러오지 못한 뒤 키보드 [검색]으로도 다시 부른다', (tester) async {
    await openAddressSearch(tester);
    _addressFails = 1;
    await tester.enterText(find.byType(TextField), '세종대로');
    await tester.pump(AddressSearchScreen.debounce);
    await tester.pumpAndSettle();
    expect(find.text('다시 시도'), findsOneWidget);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('서울특별시청'), findsOneWidget);
  });

  testWidgets('주소검색: 키보드 [검색]은 기다리지 않고 부르고, 같은 검색어는 다시 부르지 않는다', (
    tester,
  ) async {
    await openAddressSearch(tester);
    await tester.enterText(find.byType(TextField), '세');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump(AddressSearchScreen.debounce);
    expect(_calls.where((c) => c.contains('search')), isEmpty);

    await tester.enterText(find.byType(TextField), '세종대로');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump();
    expect(find.text('서울특별시청'), findsOneWidget);
    await tester.pump(AddressSearchScreen.debounce);
    await tester.pumpAndSettle();
    // 이미 부른 검색어로 다시 눌러도 다시 부르지 않는다. 첫 검색이 포커스를 풀어 다시 누른다.
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(_calls.where((c) => c.contains('search')), hasLength(1));
  });

  testWidgets('위치 설정은 지금 쓰는 마지막 주소만 강조한다', (tester) async {
    await _start(tester);
    const saved = Place.address('서울 중구 세종대로 110', 37.5, 126.9);
    for (final (current, picked) in [
      (saved, true),
      (const Place.current(37.5, 126.9), false),
      (null, false),
    ]) {
      unawaited(
        appNav.layerSheet<Object>(
          LocationSheet(
            saved: saved,
            current: current,
            canWithdraw: false,
            paused: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<PlaceRow>(find.byType(PlaceRow)).selected,
        picked,
        reason: '$current',
      );
      await _closeSheet(tester);
    }
    await tester.pumpAndSettle();
  });

  testWidgets('위치 설정이 열린 동안 현재 위치로 바뀌면 마지막 주소 강조를 끈다', (tester) async {
    await _start(tester);
    const saved = Place.address('서울 중구 세종대로 110', 37.5, 126.9);
    await LocationStore.saveAddress(saved);
    homeLocation.set((place: saved, failed: false));
    unawaited(homeLocation.open());
    await tester.pumpAndSettle();
    bool picked() => tester.widget<PlaceRow>(find.byType(PlaceRow)).selected;
    expect(picked(), isTrue);
    homeLocation.set((place: const Place.current(37.5, 126.9), failed: false));
    await tester.pump();
    expect(picked(), isFalse);
    await _closeSheet(tester);
    await tester.pumpAndSettle();
  });

  testWidgets('주소검색: 결과가 한 화면에 다 들어가도 다음 쪽을 받는다', (tester) async {
    await openAddressSearch(tester);
    // 큰 화면이라 첫 10건이 스크롤 없이 다 보인다.
    tester.view.physicalSize = const Size(1170, 9000);
    await tester.pump();
    await tester.enterText(find.byType(TextField), '많은로');
    await tester.pump(AddressSearchScreen.debounce);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(_calls.where((c) => c.contains('search')), [
      '/pickup/addresses/search {"keyword":"많은로","page":1}',
      '/pickup/addresses/search {"keyword":"많은로","page":2}',
    ]);
    expect(find.text('많은건물15'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('20곳씩 보이고 목록 끝에서 다음 20곳을 받는다', (tester) async {
    _stores = [
      for (var i = 1; i <= 25; i++) _store(i, '점포$i', orders: 100 - i),
    ];
    await _start(tester);
    expect(
      _calls.last,
      '/pickup/stores/cards?${[for (var i = 1; i <= 20; i++) i].join(',')}',
    );
    await tester.scrollUntilVisible(find.text('점포25'), 300);
    expect(_calls.last, '/pickup/stores/cards?21,22,23,24,25');
  });

  testWidgets('앱으로 돌아와 영업 상태가 바뀌어 순서가 달라져도 보던 자리 · 개수는 그대로다', (tester) async {
    _stores = [
      for (var i = 1; i <= 25; i++) _store(i, '점포$i', orders: 100 - i),
    ];
    await _start(tester);
    await tester.scrollUntilVisible(find.text('점포25'), 300);
    await tester.pumpAndSettle();
    ScrollPosition list() => tester
        .state<ScrollableState>(
          find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        )
        .position;
    final offset = list().pixels;

    // 맨 위의 점포1이 준비중이 되어 맨 뒤로 간다.
    _stores = [
      for (var i = 1; i <= 25; i++)
        _store(i, '점포$i', orders: 100 - i, open: i != 1),
    ];
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(list().pixels, offset);
    // 21곳 넘게 그대로 보이고, 점포1은 점포25 아래다.
    expect(find.text('점포25'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('점포25')).dy,
      lessThan(tester.getTopLeft(find.text('점포1')).dy),
    );
  });

  group('앱으로 돌아와 카드를 받지 않은 점포가 맨 앞에 와도 보던 목록 · 자리는 그대로다', () {
    // 45곳 가운데 맨 뒤의 준비중 점포45는 카드를 받지 않았다. 돌아왔을 때 영업을 시작해 맨 앞에 온다.
    List<Map<String, Object?>> stores({required bool open45}) => [
      for (var i = 1; i <= 45; i++)
        _store(
          i,
          '점포$i',
          orders: i == 45 ? 999 : 100 - i,
          open: i != 45 || open45,
        ),
    ];

    Future<double Function()> scrolled(WidgetTester tester) async {
      _stores = stores(open45: false);
      await _start(tester);
      await tester.scrollUntilVisible(find.text('점포25'), 300);
      await tester.pumpAndSettle();
      expect(
        _calls.where((c) => c.contains('cards') && c.contains('45')),
        isEmpty,
      );
      _stores = stores(open45: true);
      return () => tester
          .state<ScrollableState>(
            find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            ),
          )
          .position
          .pixels;
    }

    void resume(WidgetTester tester) => tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    testWidgets('카드를 받은 뒤 순서를 바꾼다', (tester) async {
      final pixels = await scrolled(tester);
      final offset = pixels();
      resume(tester);
      await tester.pumpAndSettle();
      expect(pixels(), offset);
      expect(find.text('점포25'), findsOneWidget);
      expect(_calls.last, contains('45'));
    });

    testWidgets('카드 응답이 늦어도 그동안 보던 목록이 남는다', (tester) async {
      final pixels = await scrolled(tester);
      final offset = pixels();
      final gate = _cardsGate = Completer<void>();
      resume(tester);
      await tester.pump();
      await tester.pump();
      expect(find.text('점포25'), findsOneWidget);
      expect(pixels(), offset);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('점포25'), findsOneWidget);
      expect(pixels(), offset);
    });

    testWidgets('카드를 받지 못해도 보던 목록이 남는다', (tester) async {
      final pixels = await scrolled(tester);
      final offset = pixels();
      _cardsFail = true;
      resume(tester);
      await tester.pumpAndSettle();
      expect(find.text('점포25'), findsOneWidget);
      expect(pixels(), offset);
      expect(find.text('다시 시도'), findsNothing);
    });
  });

  testWidgets('겹쳐 부른 점포 목록은 늦게 온 앞 응답이 새 목록을 덮지 않는다', (tester) async {
    await _start(tester);
    // 앱 복귀로 다시 받는 사이 [초기화]로 또 받는다. 앞 응답이 나중에 온다.
    _stores = [_store(1, '옛점', km: 0.3)];
    final gate = _storesGate = Completer<void>();
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    _stores = [_store(2, '새점', km: 0.3)];
    await tester.tap(find.text('초기화'));
    await tester.pumpAndSettle();
    expect(find.text('새점'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('새점'), findsOneWidget);
    expect(find.text('옛점'), findsNothing);
  });

  testWidgets('카드를 받지 못하면 [다시 시도]', (tester) async {
    _cardsFail = true;
    await _start(tester);
    expect(find.text('다시 시도'), findsOneWidget);
    expect(find.text('먼점'), findsNothing);
    _cardsFail = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('먼점'), findsOneWidget);
  });

  testWidgets('일시 중지: 동의는 그대로, 위치를 읽지 않고 앱을 다시 열어도 이어진다', (tester) async {
    await _allowed();
    await _start(tester);
    await tester.tap(find.text('현재위치 사용 중'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('일시 중지'));
    await tester.pumpAndSettle();
    expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
    expect(await LocationStore.agreedVersion(), isNotNull);
    // 앞서 남긴 확인자료는 지우지 않고, 새로 남기지 않는다.
    expect(await LocationStore.records(), hasLength(1));

    // 앱으로 돌아와도 읽지 않는다.
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
    expect(await LocationStore.paused(), isTrue);

    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('다시 켜기'));
    await tester.pumpAndSettle();
    expect(find.text('위치기반서비스 이용약관'), findsNothing);
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(await LocationStore.records(), hasLength(2));
  });

  testWidgets('대략적인 위치면 안내 한 줄, 정확한 위치로 바꾸고 돌아오면 사라진다', (tester) async {
    const notice = '정확한 위치를 사용하지 않아 거리가 실제와 다를 수 있습니다.';
    await _allowed();
    _device.approx = true;
    await _start(tester);
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(find.text(notice), findsOneWidget);

    _device.approx = false;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text(notice), findsNothing);
  });

  testWidgets('주소를 쓰는 동안에는 대략적인 위치 안내를 보이지 않는다', (tester) async {
    await _allowed();
    _device.approx = true;
    await _start(tester);
    await tester.tap(find.text('현재위치 사용 중'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('주소 검색'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '세종대로');
    await tester.pump(AddressSearchScreen.debounce);
    await tester.pumpAndSettle();
    await tester.tap(find.text('서울특별시청'));
    await tester.pumpAndSettle();
    expect(find.textContaining('정확한 위치를 사용하지 않아'), findsNothing);
  });

  testWidgets('OS 권한 창이 닫혀 앱으로 돌아와도 위치를 한 번만 읽는다', (tester) async {
    await _start(tester);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('현재 위치 사용'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('동의'));
    await tester.pumpAndSettle();
    await tester.pump(LocationSheet.answerWait);
    await tester.tap(find.text('동의'));
    await tester.pumpAndSettle();
    _device.position = (lat: _lat, lng: _lng);
    // 권한을 허용한 뒤 OS 창이 닫히며 앱이 다시 앞으로 온다.
    _device.current = LocationPermission.whileInUse;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(LocationSheet.answerWait);
    await tester.tap(find.text('계속'));
    await tester.pumpAndSettle();
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(_device.reads, 1);
    expect(await LocationStore.records(), hasLength(1));
  });

  /// 동의 · 권한이 있고 마지막 주소는 없다. 현재 위치 읽기는 끝나지 않게 붙잡는다.
  Future<void> startReadingNoAddress(WidgetTester tester) async {
    await _allowed();
    _device.hold = Completer<void>();
    await _start(tester, settle: false);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('마지막 주소가 없으면 읽는 동안 기준 위치 없는 목록을 먼저 보이고, 읽으면 현재 위치로 바꾼다', (
    tester,
  ) async {
    await startReadingNoAddress(tester);
    expect(find.text('위치를 확인하는 중'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('주문많은 순'), findsOneWidget);
    expect(find.textContaining('도보'), findsNothing);
    _device.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(find.text('가까운 순'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+m 도보 5분')), findsOneWidget);
  });

  testWidgets('마지막 주소가 없고 읽지 못하면 먼저 보인 목록을 유지한다', (tester) async {
    await startReadingNoAddress(tester);
    _device.position = null;
    _device.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('현재 위치를 확인할 수 없습니다'), findsOneWidget);
    expect(find.text('주문많은 순'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('읽는 동안 [가까운순]의 위치 창을 닫고 바꾼 정렬은 위치를 읽은 뒤에도 그대로다', (tester) async {
    await startReadingNoAddress(tester);
    Future<void> pick(String sort) async {
      await tester.tap(find.text(sort).last);
      await tester.pumpAndSettle();
    }

    await pick('주문많은 순');
    await pick('가까운 순');
    await tester.pump(LocationSheet.answerWait);
    await _closeSheet(tester);
    await tester.pumpAndSettle();
    await pick('주문많은 순');
    await pick('찜 많은 순');
    _device.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(find.text('찜 많은 순'), findsOneWidget);
  });

  testWidgets('읽는 동안 고객이 바꾼 정렬은 위치를 읽은 뒤에도 그대로다', (tester) async {
    await startReadingNoAddress(tester);
    await tester.tap(find.text('주문많은 순'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('찜 많은 순').last);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    _device.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(find.text('찜 많은 순'), findsOneWidget);
  });

  /// 동의 · 권한이 있고 마지막 주소가 있다. 현재 위치 읽기는 끝나지 않게 붙잡는다.
  Future<void> startReading(WidgetTester tester) async {
    await _allowed();
    SharedPreferences.setMockInitialValues({
      'location.agreed': true,
      'location.version': DemoMemberApi.termsVersion,
      'place.address': '서울 중구 무교로 16',
      'place.lat': _lat + 0.02,
      'place.lng': _lng,
    });
    _device.hold = Completer<void>();
    await _start(tester, settle: false);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('현재 위치를 읽는 동안 마지막 주소로 목록을 먼저 보이고, 읽으면 현재 위치로 바꾼다', (
    tester,
  ) async {
    await startReading(tester);
    expect(find.text('서울 중구 무교로 16'), findsOneWidget);
    expect(find.text('현재위치 사용 중'), findsNothing);
    expect(find.text('위치를 확인하는 중'), findsNothing);
    expect(find.text('가까운점'), findsOneWidget);
    _device.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+m 도보 5분')), findsOneWidget);
  });

  testWidgets('현재 위치를 읽지 못하면 먼저 보인 주소 기준 목록을 유지한다', (tester) async {
    await startReading(tester);
    _device.position = null;
    _device.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('서울 중구 무교로 16'), findsOneWidget);
    expect(find.text('현재위치 사용 중'), findsNothing);
    expect(find.text('가까운점'), findsOneWidget);
  });

  testWidgets('먼저 보인 주소로 읽는 사이 동의를 철회하면 늦게 끝난 읽기가 덮지 않는다', (tester) async {
    await startReading(tester);
    await tester.tap(find.text('서울 중구 무교로 16'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('위치기반서비스 동의 철회'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('철회'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    _device.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('서울 중구 무교로 16'), findsOneWidget);
    expect(find.text('현재위치 사용 중'), findsNothing);
  });

  testWidgets('위치를 읽는 사이 고객이 정한 주소는 늦게 끝난 읽기가 덮지 않는다', (tester) async {
    await _allowed();
    SharedPreferences.setMockInitialValues({
      'location.agreed': true,
      'location.version': DemoMemberApi.termsVersion,
      'place.address': '서울 중구 무교로 16',
      'place.lat': _lat,
      'place.lng': _lng,
    });
    _device.hold = Completer<void>();
    await _start(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 100));
    // 목록 로딩 표시가 돌고 있어 pumpAndSettle 대신 조금씩 넘긴다.
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    // 읽는 동안 버튼에는 먼저 보인 마지막 주소가 있다.
    await tester.tap(find.text('서울 중구 무교로 16'));
    await settle();
    await tester.tap(find.text('서울 중구 무교로 16').last);
    await settle();
    expect(find.text('마지막에 정한 주소'), findsNothing);
    _device.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('서울 중구 무교로 16'), findsOneWidget);
    expect(find.text('현재위치 사용 중'), findsNothing);
  });

  testWidgets('좌표를 찾지 못한 주소는 토스트만 띄우고 기준 위치를 바꾸지 않는다', (tester) async {
    await _start(tester);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('주소 검색'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '없는로');
    await tester.pump(AddressSearchScreen.debounce);
    await tester.pumpAndSettle();
    await tester.tap(find.text('없는건물'));
    await tester.pumpAndSettle();
    expect(find.text('이 주소의 위치를 찾지 못했습니다.'), findsOneWidget);
    expect(find.text('주소검색'), findsOneWidget);
    expect(await LocationStore.savedAddress(), isNull);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('카드 응답에 없는 점포는 숨기고, 개수에서도 빼고, 로딩을 끝낸다', (tester) async {
    _hidden = {3};
    await _start(tester);
    expect(find.text('중간점'), findsNothing);
    expect(find.text('가까운점'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('주소를 쓰는 중에 앱으로 돌아오면 위치를 다시 읽지 않는다', (tester) async {
    await _allowed();
    SharedPreferences.setMockInitialValues({
      'place.address': '서울 중구 무교로 16',
      'place.lat': _lat,
      'place.lng': _lng,
    });
    await _start(tester);
    final before = _device.reads;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(_device.reads, before);
    expect(find.text('서울 중구 무교로 16'), findsOneWidget);
  });

  testWidgets('일시 중지는 앱을 새로 열어도 이어진다', (tester) async {
    await _allowed();
    SharedPreferences.setMockInitialValues({
      'location.agreed': true,
      'location.version': DemoMemberApi.termsVersion,
      'location.paused': true,
    });
    await _start(tester);
    expect(_device.reads, 0);
    expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
  });

  testWidgets('약관 버전이 바뀌면 위치를 읽지 않고 [현재 위치 사용]에서 다시 묻는다', (tester) async {
    await _allowed();
    SharedPreferences.setMockInitialValues({
      'location.agreed': true,
      'location.version': '이전',
    });
    await _start(tester);
    expect(_device.reads, 0);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    expect(find.text('일시 중지'), findsNothing);
    await tester.tap(find.text('현재 위치 사용'));
    await tester.pumpAndSettle();
    expect(find.text('동의'), findsOneWidget);
  });

  for (final act in ['위치기반서비스 동의 철회', '일시 중지']) {
    testWidgets('처음 읽는 사이 $act 하면 늦게 끝난 읽기를 버리고 기록하지 않는다', (tester) async {
      await _allowed();
      _device.hold = Completer<void>();
      await _start(tester, settle: false);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('위치를 확인하는 중'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text(act));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      if (find.text('철회').evaluate().isNotEmpty) {
        await tester.tap(find.text('철회'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      _device.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('현재위치 사용 중'), findsNothing);
      expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
      expect(await LocationStore.records(), isEmpty);
    });
  }

  testWidgets('읽는 중에 시트를 닫으면 결과를 버리고 위에 연 화면을 닫지 않는다', (tester) async {
    await _allowed();
    SharedPreferences.setMockInitialValues({
      'location.agreed': true,
      'location.version': DemoMemberApi.termsVersion,
      'location.paused': true,
    });
    await _start(tester);
    _device.hold = Completer<void>();
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('다시 켜기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // 시트 바깥을 눌러 닫고 주소검색을 연다.
    await tester.tapAt(const Offset(200, 60));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('위치 설정'), findsNothing);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('주소 검색'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    _device.hold!.complete();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.text('주소검색'), findsOneWidget);
    expect(appNav.navigatorKey.currentState!.canPop(), isTrue);
    expect(await LocationStore.paused(), isTrue);
    expect(await LocationStore.records(), isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('앱으로 돌아와도 보던 자리 · 개수를 유지한다', (tester) async {
    _stores = [for (var i = 1; i <= 60; i++) _store(i, '가$i점', km: i * 0.01)];
    await _allowed();
    await _start(tester);
    for (var i = 0; i < 6; i++) {
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
    }
    double offset() => PrimaryScrollController.of(
      tester.element(find.byType(CustomScrollView).first),
    ).offset;
    final before = offset();
    expect(before, greaterThan(0));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(_device.reads, 2);
    expect(offset(), before);
  });

  testWidgets('시트에서 위치 서비스가 꺼진 것을 확인하면 앞서 읽은 현재 위치를 쓰지 않는다', (tester) async {
    await _allowed();
    await _start(tester);
    _device.service = false;
    await tester.tap(find.text('현재위치 사용 중'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('현재 위치 사용'));
    await tester.pumpAndSettle();
    expect(find.text('기기의 위치 서비스가 꺼져 있습니다.'), findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    await _closeSheet(tester);
    await tester.pumpAndSettle();
    expect(find.text('현재위치 사용 중'), findsNothing);
    expect(find.text('현재 위치를 확인할 수 없습니다'), findsOneWidget);
  });

  testWidgets('위치 권한을 끈 뒤 시트를 닫아도 현재 위치를 쓰지 않는다', (tester) async {
    await _allowed();
    await _start(tester);
    _device.current = LocationPermission.deniedForever;
    await tester.tap(find.text('현재위치 사용 중'));
    await tester.pumpAndSettle();
    await _closeSheet(tester);
    await tester.pumpAndSettle();
    expect(find.text('현재위치 사용 중'), findsNothing);
  });

  testWidgets('저장값이 깨져도 위치 버튼이 열린다', (tester) async {
    SharedPreferences.setMockInitialValues({
      'place.address': 'x',
      'place.lat': 'y',
      'place.lng': 1.0,
    });
    // 깨진 값은 보고된다. 보고는 모아서 확인한다.
    final reported = <String>[];
    final original = FlutterError.onError;
    FlutterError.onError = (d) => reported.add(d.context.toString());
    addTearDown(() => FlutterError.onError = original);
    await _start(tester);
    expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
    await tester.tap(find.text('설정한 위치가 없습니다'));
    await tester.pumpAndSettle();
    expect(find.text('위치 설정'), findsOneWidget);
    expect(reported, everyElement('savedAddress'));
    FlutterError.onError = original;
  });
}

/// 바텀시트 위의 어둠을 눌러 맨 위 시트를 닫는다.
Future<void> _closeSheet(WidgetTester tester) =>
    tester.tapAt(const Offset(5, 5));
