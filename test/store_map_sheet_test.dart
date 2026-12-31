import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pickup/api/api_client.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/store/store_map_sheet.dart';

import 'app.dart';

/// 지도 칸 대신 끼우는 가짜. 만든 횟수와 알림 함수를 기록한다.
class _FakeMap {
  final pages = <Uri>[];
  VoidCallback? ready;
  VoidCallback? fail;
  VoidCallback? gone;

  Widget build(
    Uri page, {
    required VoidCallback onReady,
    required VoidCallback onFail,
    required VoidCallback onGone,
  }) {
    pages.add(page);
    ready = onReady;
    fail = onFail;
    gone = onGone;
    return const ColoredBox(color: Colors.green, key: Key('map'));
  }
}

Map<String, Object?> _info({double? lat = 37.6, double? lng = 127.0}) => {
  'storeId': 1,
  'name': '무교점',
  'bizCeoName': null,
  'bizRegistrationNumber': null,
  'address': '서울 중구 무교로 16',
  'latitude': lat,
  'longitude': lng,
  'phone': null,
  'businessHours': <Object>[],
  'breakTimes': {'weekday': null, 'weekend': null},
  'introduction': null,
  'notice': null,
  'amenities': <Object>[],
  'snsUrl': null,
};

late _FakeMap _map;

Future<void> _openSheet(WidgetTester tester, Map<String, Object?> info) async {
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  api = ApiClient(
    'http://t',
    client: MockClient(
      (req) async => req.url.path == '/pickup/stores/1/info'
          ? http.Response.bytes(utf8.encode(jsonEncode(info)), 200)
          : http.Response('{}', 404),
    ),
  );
  await tester.pumpWidget(memberApp());
  await tester.pumpAndSettle();
  appNav.push<void>(AppScreen.storeInfo, args: (storeId: 1, productId: null));
  await tester.pumpAndSettle();
  await tester.tap(find.text('지도보기'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() {
    _map = _FakeMap();
    storeMapView = _map.build;
  });

  testWidgets('[지도보기]는 점포 번호만 넣은 지도 페이지를 열고, 다 그리면 지도를 보인다', (tester) async {
    await _openSheet(tester, _info());
    expect(_map.pages, [Uri.parse('http://t/pickup/stores/1/map')]);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(mapOpenKakaoText), findsOneWidget);
    // 시안대로 제목 · [닫기]가 없다
    expect(find.text('닫기'), findsNothing);
    _map.ready!();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(const Key('map')), findsOneWidget);
    // 다 그린 뒤의 오류는 보지 않는다
    _map.fail!();
    await tester.pump();
    expect(find.text(mapFailedText), findsNothing);
    // 10초가 지나도 그대로다
    await tester.pump(mapLoadTimeout);
    expect(find.text(mapFailedText), findsNothing);
  });

  testWidgets('불러오지 못하면 안내와 [다시 시도], [카카오맵에서 보기]는 그대로', (tester) async {
    await _openSheet(tester, _info());
    _map.fail!();
    await tester.pump();
    expect(find.text(mapFailedText), findsOneWidget);
    expect(find.text(mapOpenKakaoText), findsOneWidget);
    await tester.tap(find.text('다시 시도'));
    await tester.pump();
    expect(_map.pages, hasLength(2));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    _map.ready!();
    await tester.pump();
    expect(find.text(mapFailedText), findsNothing);
  });

  testWidgets('10초 안에 다 그리지 못하면 불러오기 실패다', (tester) async {
    await _openSheet(tester, _info());
    await tester.pump(mapLoadTimeout - const Duration(milliseconds: 600));
    expect(find.text(mapFailedText), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(mapFailedText), findsOneWidget);
    // 늦게 온 ready 는 보지 않는다
    _map.ready!();
    await tester.pump();
    expect(find.text(mapFailedText), findsOneWidget);
  });

  testWidgets('다 그린 뒤 웹뷰 프로세스가 끝나면 실패 안내로 바꾼다', (tester) async {
    await _openSheet(tester, _info());
    _map.ready!();
    await tester.pump();
    _map.fail!(); // 다른 늦은 오류는 그대로 무시한다
    await tester.pump();
    expect(find.text(mapFailedText), findsNothing);
    _map.gone!();
    await tester.pump();
    expect(find.text(mapFailedText), findsOneWidget);
    await tester.tap(find.text('다시 시도'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('[다시 시도] 뒤에는 앞 지도가 늦게 보낸 알림을 보지 않는다', (tester) async {
    await _openSheet(tester, _info());
    final oldReady = _map.ready!, oldFail = _map.fail!;
    await tester.pump(mapLoadTimeout);
    await tester.tap(find.text('다시 시도'));
    await tester.pump();
    oldReady();
    oldFail();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(mapFailedText), findsNothing);
    _map.ready!();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('좌표가 없어도 [지도보기]가 보이고, 창은 안내와 주소를 보인다', (tester) async {
    await _openSheet(tester, _info(lat: null, lng: null));
    expect(find.text(mapNoCoordinateText), findsOneWidget);
    expect(find.text('서울 중구 무교로 16'), findsWidgets);
    expect(_map.pages, isEmpty);
    await tester.pump(mapLoadTimeout);
    expect(find.text(mapFailedText), findsNothing);
  });

  testWidgets('기기 뒤로가기는 창만 닫는다(NAV-12)', (tester) async {
    await _openSheet(tester, _info());
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(mapOpenKakaoText), findsNothing);
    expect(find.text('지도보기'), findsOneWidget);
  });

  group('주소', () {
    final page = Uri.parse('https://api.example/pickup/stores/1/map');

    test('지도 페이지 자체의 HTTP 오류만 실패다', () {
      expect(isMapPageError(page, page), isTrue);
      expect(isMapPageError(page, null), isTrue); // iOS 는 요청 주소를 주지 않는다
      expect(
        isMapPageError(page, Uri.parse('https://t1.daumcdn.net/tile.png')),
        isFalse,
      );
    });

    test('창 안에서는 지도 페이지만 연다', () {
      expect(allowMapNavigation(page, page, mainFrame: true), isTrue);
      expect(
        allowMapNavigation(page, page.replace(fragment: 'a'), mainFrame: true),
        isTrue,
      );
      expect(
        allowMapNavigation(
          page,
          Uri.parse('https://map.kakao.com/'),
          mainFrame: true,
        ),
        isFalse,
      );
      expect(
        allowMapNavigation(
          page,
          page.replace(path: '/pickup/stores/2/map'),
          mainFrame: true,
        ),
        isFalse,
      );
      expect(
        allowMapNavigation(page, page.replace(scheme: 'http'), mainFrame: true),
        isFalse,
      );
    });

    test('[카카오맵에서 보기]는 좌표가 있으면 앱 → 웹 지도, 없으면 주소 검색', () {
      const s = (
        storeId: 1,
        name: '무교 점',
        address: '서울 중구 무교로 16',
        latitude: 37.6,
        longitude: 127.0,
      );
      expect(kakaoMapUris(s), [
        Uri.parse('kakaomap://look?p=37.6,127.0'),
        Uri.parse('https://map.kakao.com/link/map/무교%20점,37.6,127.0'),
      ]);
      expect(
        kakaoMapUris((
          storeId: 1,
          name: '무교 점',
          address: '서울 중구 무교로 16',
          latitude: null,
          longitude: null,
        )),
        [Uri.parse('https://map.kakao.com/link/search/서울%20중구%20무교로%2016')],
      );
      // 주소가 비었으면 점포 이름으로 찾는다
      expect(
        kakaoMapUris((
          storeId: 1,
          name: '무교 점',
          address: ' ',
          latitude: null,
          longitude: null,
        )),
        [Uri.parse('https://map.kakao.com/link/search/무교%20점')],
      );
    });
  });
}
