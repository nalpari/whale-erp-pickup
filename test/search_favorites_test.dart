import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pickup/api/api_client.dart';
import 'package:pickup/favorites/favorite_state.dart';
import 'package:pickup/favorites/favorites_tab.dart';
import 'package:pickup/home/home_location.dart';
import 'package:pickup/home/home_models.dart';
import 'package:pickup/home/list_parts.dart';
import 'package:pickup/home/location.dart';
import 'package:pickup/home/location_sheet.dart';
import 'package:pickup/member/demo_member_api.dart';
import 'package:pickup/member/member_api.dart';
import 'package:pickup/member/member_scope.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/search/search_screen.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/photo.dart';
import 'package:pickup/widgets/store_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'fake_location.dart';

/// 서울시청 근처. 위도 0.009 ≈ 1km.
const _lat = 37.5665;
const _lng = 126.978;

Map<String, Object?> _store(
  int id,
  String name, {
  double? km,
  bool? open,
  int orders = 0,
}) => {
  'storeId': id,
  'name': name,
  'latitude': _lat + (km ?? _km[id] ?? 0.3) * 0.009,
  'longitude': _lng,
  'isOpen': open ?? !_closed.contains(id),
  'orderCount': orders,
  'favoriteCount': _count[id] ?? 0,
};

final _calls = <String>[];

/// 가짜 서버 값. 시험마다 setUp 에서 다시 채운다.
var _home = <Map<String, Object?>>[];
var _searchStores = <Map<String, Object?>>[];
var _searchMenus = <Map<String, Object?>>[];

/// 점포별 찜 수와 이 고객이 찜한 점포(찜한 시각).
var _count = <int, int>{};
var _mine = <int, String>{};
var _names = <int, String>{};
var _closed = <int>{};

/// 찜 목록 응답의 점포별 거리(km). 없으면 0.3.
var _km = <int, double>{};

/// 카드 응답에서 뺄 점포(숨김)와, 요청에 들어 있으면 실패로 답할 점포.
var _hiddenCards = <int>{};
var _failCards = <int>{};

/// 카드 응답에 사진 주소를 넣는다.
var _photos = false;

/// 찜 넣기 · 빼기를 붙잡는다. 시험이 complete 해야 응답한다.
Completer<void>? _hold;

/// 찜 목록 응답을 붙잡는다. 응답 값은 붙잡기 전에 정해진다(먼저 나간 요청).
Completer<void>? _holdList;
var _favStatus = 204;

/// 카드 응답을 붙잡는다.
Completer<void>? _holdCards;

/// 점포 머리 응답을 실패로 답한다.
var _failHead = false;

http.Response _json(Object? body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

Future<http.Response> _serve(http.Request req) async {
  final path = req.url.path;
  _calls.add(
    path == '/pickup/stores/cards'
        ? '$path?${req.url.queryParameters['ids']}'
        : '${req.method} $path',
  );
  final fav = RegExp(r'^/pickup/me/favorites/(\d+)$').firstMatch(path);
  if (fav != null) {
    final id = int.parse(fav[1]!);
    if (_hold != null) await _hold!.future;
    if (_favStatus != 204) {
      return _json({
        'message': _favStatus == 409 ? '즐겨찾기는 100개까지 넣을 수 있습니다.' : '오류',
      }, _favStatus);
    }
    if (req.method == 'PUT' && !_mine.containsKey(id)) {
      _mine[id] = DateTime.now().toIso8601String();
      _count[id] = (_count[id] ?? 0) + 1;
    }
    if (req.method == 'DELETE' && _mine.remove(id) != null) {
      _count[id] = _count[id]! - 1;
    }
    return http.Response('', 204);
  }
  final head = RegExp(r'^/pickup/stores/(\d+)$').firstMatch(path);
  if (head != null) {
    if (_failHead) return _json({'message': '오류'}, 500);
    final id = int.parse(head[1]!);
    return _json({
      'storeId': id,
      'name': _names[id],
      'introduction': null,
      'notice': null,
      'images': <Object>[],
      'isOpen': true,
      'orderCount': 34,
      'favoriteCount': _count[id] ?? 0,
      'isFavorite': _mine.containsKey(id),
    });
  }
  if (RegExp(r'^/pickup/stores/\d+/menus$').hasMatch(path)) {
    return _json({'sections': <Object>[], 'uncategorized': <Object>[]});
  }
  switch (path) {
    case '/pickup/stores':
      return _json({'items': _home, 'total': _home.length});
    case '/pickup/stores/cards':
      final ids = req.url.queryParameters['ids']!.split(',').map(int.parse);
      final hold = _holdCards;
      _holdCards = null;
      await hold?.future;
      if (ids.any(_failCards.contains)) return _json({'message': '오류'}, 500);
      return _json({
        'items': [
          for (final id in ids.map((i) => '$i'))
            if (!_hiddenCards.contains(int.parse(id)))
              {
                'storeId': int.parse(id),
                'address': '서울 중구 무교로 $id (무교동)',
                'imageUrl': _photos ? 'http://t/$id.jpg' : null,
                'menuNames': ['아메리카노', '라떼', '쿠키'],
              },
        ],
      });
    case '/pickup/stores/search':
      return _json({
        'stores': {'items': _searchStores, 'total': _searchStores.length},
        'menuStores': {'items': _searchMenus, 'total': _searchMenus.length},
      });
    case '/pickup/me/favorites':
      final q = req.url.queryParameters['q'] ?? '';
      final items = [
        for (final e in _mine.entries)
          if (_names[e.key]!.contains(q))
            {..._store(e.key, _names[e.key]!), 'favoritedAt': e.value},
      ];
      if (_holdList != null) await _holdList!.future;
      return _json({'items': items, 'total': items.length});
  }
  return _json({'message': '없음'}, 404);
}

Future<String?> _token({String? expired}) async => 'tok';

Future<void> _start(WidgetTester tester, {bool member = true}) async {
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  _calls.clear();
  api = ApiClient(
    'http://t',
    accessToken: member ? _token : null,
    client: MockClient(_serve),
  );
  await tester.pumpWidget(member ? memberApp(location: _agreed) : guestApp());
  await tester.pumpAndSettle();
}

/// 동의했고 권한이 있고 시청 앞에 있다.
var _agreed = false;
void _allowed() {
  _agreed = true;
  deviceLocation = FakeLocation(
    current: LocationPermission.whileInUse,
    position: (lat: _lat, lng: _lng),
  );
}

Future<void> _toastGone(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 3));

Future<void> _openSearch(WidgetTester tester) async {
  await tester.tap(find.text('매장명, 메뉴검색'));
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String q) async {
  await tester.enterText(find.byType(TextField), q);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

Future<void> _openStore(WidgetTester tester, int id) async {
  appNav.push<void>(AppScreen.storeMain, args: (storeId: id, productId: null));
  await tester.pumpAndSettle();
}

/// 정렬 버튼을 눌러 바텀시트에서 [next] 를 누른다.
Future<void> _pickSort(WidgetTester tester, String current, String next) async {
  await tester.tap(find.text(current).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(next).last);
  await tester.pumpAndSettle();
}

/// [names] 가 화면에 보이는 순서(위 → 아래, 왼쪽 → 오른쪽).
List<String> _order(
  WidgetTester tester,
  List<String> names, {
  bool across = false,
}) {
  Offset at(String n) => tester.getTopLeft(find.text(n));
  return [...names]..sort(
    (a, b) =>
        across ? at(a).dx.compareTo(at(b).dx) : at(a).dy.compareTo(at(b).dy),
  );
}

/// 점포 메인의 [찜]이 켜졌거나 꺼진 모양.
Finder _star(bool on) => find.byWidgetPredicate(
  (w) => w is InfoButton && w.text == '찜' && (w.on ?? false) == on,
);
Finder get _starOn => _star(true);
Finder get _starOff => _star(false);

void main() {
  setUp(() {
    _agreed = false;
    _hold = null;
    _holdList = null;
    _holdCards = null;
    _favStatus = 204;
    _failHead = false;
    _names = {1: '무교점', 2: '시청점', 3: '을지로점'};
    _count = {1: 28, 2: 5, 3: 0};
    _mine = {};
    _closed = {};
    _km = {};
    _hiddenCards = {};
    _failCards = {};
    _photos = false;
    _home = [_store(1, '무교점', orders: 34)];
    _searchStores = [];
    _searchMenus = [];
  });

  group('최근 검색어', () {
    test('맨 위에 넣고, 같은 말은 위로 옮기고, 10개까지 보관한다', () async {
      for (var i = 0; i < 11; i++) {
        await RecentSearches.add('말$i');
      }
      var r = await RecentSearches.load();
      expect(r, hasLength(10));
      expect(r.first, '말10');
      expect(r, isNot(contains('말0')));
      r = await RecentSearches.add('말5');
      expect(r.first, '말5');
      expect(r.where((x) => x == '말5'), hasLength(1));
      r = await RecentSearches.remove('말5');
      expect(r, isNot(contains('말5')));
      expect(await RecentSearches.clear(), isEmpty);
    });

    testWidgets('누르면 찾고, [삭제] · [전체 삭제]는 확인 없이 지운다', (tester) async {
      SharedPreferences.setMockInitialValues({
        'search.recent': ['라떼', '커피'],
      });
      await _start(tester);
      await _openSearch(tester);
      expect(find.text('최근 검색어'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('라떼 삭제'));
      await tester.pumpAndSettle();
      expect(find.text('라떼'), findsNothing);
      expect(find.text('커피'), findsOneWidget);
      await tester.tap(find.text('전체 삭제'));
      await tester.pumpAndSettle();
      expect(find.text('최근 검색어'), findsNothing);
      expect(await RecentSearches.load(), isEmpty);
    });

    testWidgets('열려 있는 검색 화면도 회원이 바뀌어 지우면 목록을 다시 읽는다', (tester) async {
      SharedPreferences.setMockInitialValues({
        'search.recent': ['라떼'],
      });
      await _start(tester);
      await _openSearch(tester);
      expect(find.text('라떼'), findsOneWidget);
      await tester.runAsync(RecentSearches.signedOut);
      await tester.pumpAndSettle();
      expect(find.text('최근 검색어'), findsNothing);
    });

    testWidgets('X 를 빠르게 두 번 눌러도 올라온 다음 줄은 삭제하지 않는다', (tester) async {
      SharedPreferences.setMockInitialValues({
        'search.recent': ['라떼', '커피', '쿠키'],
      });
      await _start(tester);
      await _openSearch(tester);
      final spot = tester.getCenter(find.bySemanticsLabel('라떼 삭제'));
      await tester.tapAt(spot);
      await tester.pumpAndSettle();
      // 그 자리에 「커피」 줄의 X 가 올라와 있다.
      expect(tester.getCenter(find.bySemanticsLabel('커피 삭제')), spot);
      await tester.tapAt(spot);
      await tester.pumpAndSettle();
      expect(find.text('커피'), findsOneWidget);
      await tester.pump(DeleteHold.time);
      await tester.tapAt(spot);
      await tester.pumpAndSettle();
      expect(find.text('커피'), findsNothing);
      expect(await RecentSearches.load(), ['쿠키']);
    });

    testWidgets('최근 검색어를 누르면 그 말로 바로 찾는다', (tester) async {
      SharedPreferences.setMockInitialValues({
        'search.recent': ['무교'],
      });
      _searchStores = [_store(1, '무교점')];
      await _start(tester);
      await _openSearch(tester);
      await tester.tap(find.text('무교'));
      await tester.pumpAndSettle();
      expect(_calls, contains('GET /pickup/stores/search'));
      expect(find.text('매장'), findsOneWidget);
    });
  });

  group('검색 결과', () {
    testWidgets('한 섹션만 없으면 그 섹션을 표시하지 않고, 둘 다 없으면 문구', (tester) async {
      _searchMenus = [
        {
          ..._store(2, '시청점'),
          'menu': {'name': '더블샷 아메리카노', 'priceAmount': 3500},
        },
      ];
      await _start(tester);
      await _openSearch(tester);
      await _search(tester, '아메리카노');
      expect(find.text('매장'), findsNothing);
      expect(find.text('이 메뉴를 파는 매장'), findsOneWidget);
      expect(find.textContaining('더블샷 아메리카노 3,500원'), findsOneWidget);
      expect(await RecentSearches.load(), ['아메리카노']);

      _searchMenus = [];
      await _search(tester, '없는말');
      expect(find.text('검색결과가 없습니다.'), findsOneWidget);
      expect(find.text('이 메뉴를 파는 매장'), findsNothing);
    });

    testWidgets('[영업중]으로 모두 가려지면 따로 알린다', (tester) async {
      _closed = {1};
      _searchStores = [_store(1, '무교점')];
      await _start(tester);
      await _openSearch(tester);
      await _search(tester, '무교');
      expect(find.text('매장'), findsOneWidget);
      await tester.tap(find.text('영업중'));
      await tester.pumpAndSettle();
      expect(find.text('영업중인 매장이 없습니다.'), findsOneWidget);
      expect(find.text('검색결과가 없습니다.'), findsNothing);
    });

    testWidgets('[메뉴]만 5km 로 거르고, 일시 중지하면 옛 위치를 쓰지 않는다', (tester) async {
      _allowed();
      _searchStores = [_store(3, '을지로점', km: 8)];
      _searchMenus = [
        for (final (id, name, km) in [(1, '무교점', 0.3), (3, '을지로점', 8.0)])
          {
            ..._store(id, name, km: km),
            'menu': {'name': '라떼', 'priceAmount': 4000},
          },
      ];
      await _start(tester);
      await _openSearch(tester);
      await _search(tester, '라떼');
      // [매장]은 거리 제한 없이 8km 점포도 보인다. [메뉴]는 5km 안만.
      expect(find.text('을지로점'), findsOneWidget);
      expect(find.text('무교점'), findsOneWidget);
      expect(find.textContaining('도보'), findsOneWidget);
      expect(find.text('가까운 순'), findsOneWidget);

      // 검색 화면 위에서 위치 설정 바텀시트를 열어 일시 중지한다.
      unawaited(homeLocation.open());
      await tester.pumpAndSettle();
      await tester.tap(find.text('일시 중지'));
      await tester.pumpAndSettle();
      expect(homeLocation.place, isNull);
      // 기준 위치가 없어 [메뉴]도 거리로 거르지 않고, 거리 대신 동 단위 주소 · 인기순이다.
      expect(find.text('을지로점'), findsNWidgets(2));
      expect(find.textContaining('도보'), findsNothing);
      expect(find.text('인기순'), findsOneWidget);
    });

    testWidgets('어느 정렬이든 영업중 점포가 먼저, 같은 상태끼리는 그 정렬 순서다', (tester) async {
      _allowed();
      _names = {11: '영업가', 12: '영업나', 13: '준비가', 14: '준비나'};
      _closed = {13, 14};
      _searchStores = [
        _store(11, '영업가', km: 2, orders: 9),
        _store(13, '준비가', km: 0.1, orders: 99),
        _store(12, '영업나', km: 0.5, orders: 5),
        _store(14, '준비나', km: 0.3),
      ];
      _searchMenus = [
        for (final (id, name, km, orders) in [
          (21, '메뉴영업가', 2.0, 9),
          (23, '메뉴준비가', 0.1, 99),
          (22, '메뉴영업나', 0.5, 5),
        ])
          {
            ..._store(
              id,
              name,
              km: km,
              open: !name.contains('준비'),
              orders: orders,
            ),
            'menu': {'name': '라떼', 'priceAmount': 4000},
          },
      ];
      await _start(tester);
      await _openSearch(tester);
      await _search(tester, '라떼');
      const stores = ['영업가', '영업나', '준비가', '준비나'];
      const menus = ['메뉴영업가', '메뉴영업나', '메뉴준비가'];
      // 가까운 순: 준비중인 준비가(0.1km)도 영업중 둘 뒤다.
      expect(_order(tester, stores, across: true), [
        '영업나',
        '영업가',
        '준비가',
        '준비나',
      ]);
      expect(_order(tester, menus), ['메뉴영업나', '메뉴영업가', '메뉴준비가']);

      await _pickSort(tester, '가까운 순', '인기순');
      // 인기순: 영업중끼리는 주문 9인 영업가가 앞이고, 주문 99인 준비가도 영업중 둘 뒤다.
      expect(_order(tester, stores, across: true), [
        '영업가',
        '영업나',
        '준비가',
        '준비나',
      ]);
      expect(_order(tester, menus), ['메뉴영업가', '메뉴영업나', '메뉴준비가']);
    });

    test('일치한 글자만 파란색이고 대소문자를 가리지 않는다', () {
      final s = highlight('Cafe 라떼 cafe', 'CAFE', AppText.body);
      final blue = [
        for (final c in s.children!.cast<TextSpan>())
          if (c.style?.color == AppColors.primary) c.text,
      ];
      expect(blue, ['Cafe', 'cafe']);
      expect(s.toPlainText(), 'Cafe 라떼 cafe');
    });
  });

  group('찜', () {
    testWidgets('빠르게 여러 번 눌러도 마지막 모양으로 맞춘다', (tester) async {
      await _start(tester);
      await _openStore(tester, 1);
      expect(find.bySemanticsLabel('찜 28'), findsOneWidget);
      _hold = Completer();
      // 켜기 · 끄기 · 켜기 — 첫 요청이 끝나기 전에 모두 누른다.
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('찜'));
        await tester.pump();
      }
      expect(_starOn, findsOneWidget);
      expect(find.bySemanticsLabel('찜 29'), findsOneWidget);
      _hold!.complete();
      await tester.pumpAndSettle();
      // 마지막 모양(켜짐)이 첫 요청과 같아 더 보내지 않는다.
      expect(_calls.where((c) => c.contains('/pickup/me/favorites/')), [
        'PUT /pickup/me/favorites/1',
      ]);

      // 끄기 · 켜기 — 끄기를 보내는 사이 다시 켜면 끝난 뒤 한 번 더 보낸다.
      _hold = Completer();
      await tester.tap(find.text('찜'));
      await tester.pump();
      await tester.tap(find.text('찜'));
      await tester.pump();
      _hold!.complete();
      await tester.pumpAndSettle();
      expect(_calls.where((c) => c.contains('/pickup/me/favorites/')), [
        'PUT /pickup/me/favorites/1',
        'DELETE /pickup/me/favorites/1',
        'PUT /pickup/me/favorites/1',
      ]);
      expect(_starOn, findsOneWidget);
      expect(find.bySemanticsLabel('찜 29'), findsOneWidget);
      expect(_mine.keys, [1]);
    });

    testWidgets('보내는 중에 다시 받은 서버 값은 쓰지 않는다', (tester) async {
      await _start(tester);
      await _openStore(tester, 1);
      _hold = Completer();
      await tester.tap(find.text('찜'));
      await tester.pump();
      // 앱 복귀로 점포 메인을 다시 읽는다. 서버는 아직 찜 전 값(☆ · 28)이다.
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
      expect(_calls.where((c) => c == 'GET /pickup/stores/1'), hasLength(2));
      expect(_starOn, findsOneWidget);
      expect(find.bySemanticsLabel('찜 29'), findsOneWidget);
      _hold!.complete();
      await tester.pumpAndSettle();
      expect(_starOn, findsOneWidget);
    });

    testWidgets('실패하면 누르기 전 모양으로 되돌리고 서버 문구를 보인다', (tester) async {
      _favStatus = 409;
      await _start(tester);
      await _openStore(tester, 1);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(_starOff, findsOneWidget);
      expect(find.bySemanticsLabel('찜 28'), findsOneWidget);
      expect(find.text('즐겨찾기는 100개까지 넣을 수 있습니다.'), findsOneWidget);
      await _toastGone(tester);
    });

    testWidgets('비회원은 [찜]을 누르면 로그인 화면이고, 로그인하면 그 점포로 돌아와 다시 읽는다', (
      tester,
    ) async {
      await _start(tester, member: false);
      await _openStore(tester, 1);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('회원가입'), findsWidgets);
      expect(_calls.where((c) => c.contains('/pickup/me/')), isEmpty);
      _calls.clear();
      final session = MemberScope.read(tester.element(find.text('회원가입').last));
      session.value = await session.api.login(
        DemoMemberApi.demoEmail,
        DemoMemberApi.demoPassword,
        keep: true,
      );
      appNav.close(true);
      await tester.pumpAndSettle();
      expect(_starOff, findsOneWidget);
      expect(_calls, isNotEmpty);
    });

    testWidgets('비회원이 [찜] 탭을 눌러 로그인하면 찜 목록을 받는다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z'};
      await _start(tester, member: false);
      appNav.goTab(AppScreen.home);
      await tester.pumpAndSettle();
      // 로그인한 회원의 토큰을 싣는다.
      api = ApiClient(
        'http://t',
        accessToken: _token,
        client: MockClient(_serve),
      );
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        DemoMemberApi.demoEmail,
      );
      await tester.enterText(
        find.byType(TextField).last,
        DemoMemberApi.demoPassword,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, '로그인'));
      await tester.pumpAndSettle();
      expect(find.text('즐겨찾기'), findsOneWidget);
      expect(find.text('검색 결과 1곳'), findsOneWidget);
    });

    testWidgets('첫 로그아웃에서도 앞 회원의 찜을 버린다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z'};
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(favorites.isFav(1), true);
      MemberScope.read(tester.element(find.text('즐겨찾기'))).value = null;
      expect(favorites.isFav(1), isNull);
      appNav.goTab(AppScreen.home);
      await tester.pumpAndSettle();
    });

    testWidgets('회원이 바뀐 뒤 점포 메인을 다시 읽지 못해도 앞 회원의 찜을 보이지 않는다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z'};
      await _start(tester);
      await _openStore(tester, 1);
      expect(_starOn, findsOneWidget);
      _failHead = true;
      MemberScope.read(tester.element(find.text('무교점').first))
          .value = const Member(
        email: 'other@t',
        name: '다른',
        phone: '01000000000',
      );
      await tester.pumpAndSettle();
      expect(_starOn, findsNothing);
      expect(_starOff, findsOneWidget);
      await _toastGone(tester);
    });

    test('회원이 바뀌면 앞 회원의 찜과 보내는 중인 요청을 버린다', () async {
      final gate = Completer<void>();
      final sent = <String>[];
      api = ApiClient(
        'http://t',
        client: MockClient((r) async {
          sent.add(r.method);
          await gate.future;
          return http.Response('', 204);
        }),
      );
      final f = FavoriteState();
      f.seen([(id: 1, count: 5, fav: false)], since: f.version);
      final before = f.version;
      f.toggle(1);
      expect((f.isFav(1), f.count(1, 0)), (true, 6));
      f.clear();
      expect((f.isFav(1), f.count(1, 0)), (null, 5));
      gate.complete();
      await pumpEventQueue();
      f.seen([(id: 2, count: 3, fav: true)], since: before);
      expect(f.isFav(2), isNull);
      expect(f.isFav(1), isNull);
      expect(sent, ['PUT']);
      f.toggle(1);
      await pumpEventQueue();
      expect((f.isFav(1), f.count(1, 0)), (true, 6));
    });

    testWidgets('점포 메인 · 즐겨찾기 · 홈의 찜 표시와 수가 같다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z'};
      await _start(tester);
      // 홈의 점포 카드는 찜 수를 「찜 28」로 읽는다.
      expect(find.bySemanticsLabel(RegExp('찜 28')), findsOneWidget);

      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('즐겨찾기'), findsOneWidget);
      expect(find.text('검색 결과 1곳'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('찜 28')), findsOneWidget);

      await tester.tap(find.text('무교점').last);
      await tester.pumpAndSettle();
      expect(_starOn, findsOneWidget);
      expect(find.bySemanticsLabel('찜 28'), findsOneWidget);
      await tester.tap(find.text('찜').first);
      await tester.pumpAndSettle();
      expect(_starOff, findsOneWidget);
      expect(find.bySemanticsLabel('찜 27'), findsOneWidget);

      await appNav.back();
      await tester.pumpAndSettle();
      // 뺀 점포는 목록에서 바로 사라진다.
      expect(find.text('즐겨찾는 매장이 없습니다'), findsOneWidget);
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('찜 27')), findsOneWidget);
    });

    testWidgets('[★ 찜 삭제]는 바로 빼고, 실패하면 목록에 돌아온다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z', 2: '2026-12-21T00:00:00Z'};
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 2곳'), findsOneWidget);

      _favStatus = 500;
      _hold = Completer();
      await tester.tap(find.text('찜 삭제').first);
      await tester.pump();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
      _hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 2곳'), findsOneWidget);
      expect(find.text('요청을 처리하지 못했습니다.'), findsOneWidget);
      await _toastGone(tester);

      _favStatus = 204;
      _hold = null;
      await tester.tap(find.text('찜 삭제').first);
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
    });
  });

  group('즐겨찾기 목록', () {
    testWidgets('[찜 삭제]를 빠르게 두 번 눌러도 올라온 다음 점포의 찜은 빼지 않는다', (tester) async {
      _mine = {1: '2026-12-22T00:00:00Z', 2: '2026-12-20T00:00:00Z'};
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 2곳'), findsOneWidget);
      final first = find.bySemanticsLabel(RegExp('찜 삭제')).first;
      final spot = tester.getCenter(first);
      await tester.tapAt(spot);
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
      // 그 자리에 다음 점포의 [찜 삭제]가 올라와 있다.
      expect(
        tester.getCenter(find.bySemanticsLabel(RegExp('찜 삭제')).first),
        spot,
      );
      await tester.tapAt(spot);
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
      expect(favorites.isFav(2), isNot(false));
    });

    testWidgets('누르기 전에 나간 목록 요청이 늦게 와도 뺀 찜이 돌아오지 않는다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z', 2: '2026-12-21T00:00:00Z'};
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      // 탭을 다시 열어 목록을 다시 받는다. 응답(찜 2곳)은 붙잡는다.
      _holdList = Completer();
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('찜'));
      await tester.pump();
      await tester.tap(find.text('찜 삭제').first);
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
      _holdList!.complete();
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
    });

    testWidgets('숨김으로 받은 점포는 [초기화]에서 다시 받는다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z', 2: '2026-12-21T00:00:00Z'};
      _hiddenCards = {1};
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
      _hiddenCards = {};
      await tester.tap(find.text('초기화'));
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 2곳'), findsOneWidget);
    });

    testWidgets('보일 카드가 모두 있으면 [다시 시도]를 거둔다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z', 2: '2026-12-21T00:00:00Z'};
      _closed = {2};
      api = ApiClient(
        'http://t',
        accessToken: _token,
        client: MockClient(_serve),
      );
      await storeCards.fetch([1]);
      _failCards = {2};
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('다시 시도'), findsOneWidget);
      await tester.tap(find.text('영업중'));
      await tester.pumpAndSettle();
      expect(find.text('다시 시도'), findsNothing);
    });

    testWidgets('점포 메인 [찜] 전송이 끝나면 열린 찜 탭이 다시 받는다', (tester) async {
      await _start(tester);
      await _openStore(tester, 1);
      _hold = Completer();
      await tester.tap(find.text('찜'));
      await tester.pump();
      appNav.reset(AppScreen.home);
      await tester.pumpAndSettle();
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('즐겨찾는 매장이 없습니다'), findsOneWidget);
      _hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
    });

    testWidgets('찜 탭의 첫 목록을 받는 중에 찜 전송이 끝나도 그 점포가 보인다', (tester) async {
      await _start(tester);
      await _openStore(tester, 1);
      _hold = Completer();
      await tester.tap(find.text('찜'));
      await tester.pump();
      appNav.reset(AppScreen.home);
      await tester.pumpAndSettle();
      // 찜 전송이 끝나기 전에 나간 첫 목록 요청이 늦게 온다.
      final list = _holdList = Completer();
      await tester.tap(find.text('찜'));
      await tester.pump();
      _hold!.complete();
      await tester.pump();
      list.complete();
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 1곳'), findsOneWidget);
    });

    testWidgets('[검색]을 누르지 않은 입력값으로는 다시 받지 않는다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z', 2: '2026-12-21T00:00:00Z'};
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '없는');
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 2곳'), findsOneWidget);
    });

    testWidgets('마지막 주소 없이 현재 위치를 읽는 동안에는 최근 찜한 순이고, 읽으면 가까운 순이다', (
      tester,
    ) async {
      _mine = {1: '2026-12-20T00:00:00Z'};
      _allowed();
      final hold = (deviceLocation as FakeLocation).hold = Completer<void>();
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('최근 찜한 순'), findsOneWidget);
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.text('가까운 순'), findsOneWidget);
    });

    testWidgets('현재 위치를 읽는 동안에도 마지막 주소로 가까운 순이다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z'};
      _allowed();
      SharedPreferences.setMockInitialValues({
        'location.agreed': true,
        'location.version': DemoMemberApi.termsVersion,
        'place.address': '서울 중구 무교로 16',
        'place.lat': _lat,
        'place.lng': _lng,
      });
      final hold = (deviceLocation as FakeLocation).hold = Completer<void>();
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('가까운 순'), findsOneWidget);
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.text('가까운 순'), findsOneWidget);
      expect(find.text('검색 결과 1곳'), findsOneWidget);
    });

    testWidgets('위치가 없으면 최근 찜한 순이 기본이고 빈 문구 셋을 가른다', (tester) async {
      _mine = {1: '2026-12-20T00:00:00Z', 2: '2026-12-22T00:00:00Z'};
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('최근 찜한 순'), findsOneWidget);
      // 메뉴 이름은 2개다(S-FVLIST).
      expect(find.text('아메리카노, 라떼'), findsNWidgets(2));
      // 최근에 찜한 시청점이 위.
      expect(
        tester.getTopLeft(find.text('시청점')).dy,
        lessThan(tester.getTopLeft(find.text('무교점')).dy),
      );

      await tester.enterText(find.byType(TextField), '없는');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('검색결과가 없습니다.'), findsOneWidget);
      expect(find.text('검색 결과 0곳'), findsOneWidget);
      expect(_calls.last, 'GET /pickup/me/favorites');

      // [초기화]는 검색어도 지운다.
      await tester.tap(find.text('초기화'));
      await tester.pumpAndSettle();
      expect(find.text('검색 결과 2곳'), findsOneWidget);

      _mine = {};
      await tester.tap(find.text('초기화'));
      await tester.pumpAndSettle();
      expect(find.text('즐겨찾는 매장이 없습니다'), findsOneWidget);
      expect(find.text('매장 화면의 찜으로 즐겨찾기에 추가합니다'), findsOneWidget);
      expect(find.textContaining('검색 결과'), findsNothing);
    });

    testWidgets('정렬 시트의 가까운 순을 빠르게 두 번 눌러도 [현재 위치 사용]이 눌리지 않는다', (
      tester,
    ) async {
      _mine = {1: '2026-12-20T00:00:00Z'};
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('최근 찜한 순'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('가까운 순'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.tap(find.text('현재 위치 사용'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('위치기반서비스 이용약관'), findsNothing);
      await tester.pump(LocationSheet.answerWait);
      await tester.tap(find.text('현재 위치 사용'));
      await tester.pumpAndSettle();
      expect(find.text('위치기반서비스 이용약관'), findsOneWidget);
    });

    testWidgets('어느 정렬이든 영업중 찜이 먼저, 같은 상태끼리는 그 정렬 순서다', (tester) async {
      _allowed();
      _names = {11: '가영업', 12: '나영업', 13: '가준비', 14: '나준비'};
      _closed = {13, 14};
      _km = {11: 0.5, 12: 2, 13: 0.3, 14: 0.1};
      _mine = {
        11: '2026-12-20T00:00:00Z',
        12: '2026-12-21T00:00:00Z',
        13: '2026-12-23T00:00:00Z',
        14: '2026-12-22T00:00:00Z',
      };
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      const names = ['가영업', '나영업', '가준비', '나준비'];
      expect(find.text('가까운 순'), findsOneWidget);
      // 가까운 순: 가장 가까운 나준비(0.1km)도 영업중 둘 뒤다.
      expect(_order(tester, names), ['가영업', '나영업', '나준비', '가준비']);

      await _pickSort(tester, '가까운 순', '최근 찜한 순');
      // 가장 최근에 찜한 가준비도 영업중 둘 뒤다.
      expect(_order(tester, names), ['나영업', '가영업', '가준비', '나준비']);

      await _pickSort(tester, '최근 찜한 순', '가나다 순');
      expect(_order(tester, names), ['가영업', '나영업', '가준비', '나준비']);
    });

    group('앱으로 돌아와 카드를 받지 않은 찜이 맨 앞에 와도 보던 목록 · 자리는 그대로다', () {
      // 찜 45곳 가운데 맨 뒤의 준비중 점포45는 카드를 받지 않았다. 돌아왔을 때 영업을 시작해 맨 앞에 온다.
      Future<double Function()> scrolled(WidgetTester tester) async {
        _names = {for (var i = 1; i <= 45; i++) i: '점포$i'};
        // 최근 찜한 순: 점포45가 가장 최근이고, 그다음 점포1 · 점포2 … 순서다.
        _mine = {
          for (var i = 1; i <= 45; i++)
            i: DateTime.utc(
              2026,
              12,
              1,
            ).add(Duration(hours: i == 45 ? 999 : 100 - i)).toIso8601String(),
        };
        _closed = {45};
        await _start(tester);
        await tester.tap(find.text('찜'));
        await tester.pumpAndSettle();
        final list = find
            .descendant(
              of: find.byType(FavoritesTab),
              matching: find.byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              ),
            )
            .first;
        await tester.scrollUntilVisible(
          find.text('점포25'),
          300,
          scrollable: list,
        );
        await tester.pumpAndSettle();
        expect(
          _calls.where((c) => c.contains('cards') && c.contains('45')),
          isEmpty,
        );
        _closed = {};
        return () => tester.state<ScrollableState>(list).position.pixels;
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
        final hold = _holdCards = Completer<void>();
        resume(tester);
        await tester.pump();
        await tester.pump();
        expect(find.text('점포25'), findsOneWidget);
        expect(pixels(), offset);
        hold.complete();
        await tester.pumpAndSettle();
        expect(find.text('점포25'), findsOneWidget);
        expect(pixels(), offset);
      });

      testWidgets('카드를 받지 못해도 보던 목록이 남는다', (tester) async {
        final pixels = await scrolled(tester);
        final offset = pixels();
        _failCards = {45};
        resume(tester);
        await tester.pumpAndSettle();
        expect(find.text('점포25'), findsOneWidget);
        expect(pixels(), offset);
        expect(find.text('다시 시도'), findsNothing);
      });
    });

    testWidgets('[영업중]을 켜서 보일 찜이 없으면 따로 알린다', (tester) async {
      _mine = {2: '2026-12-20T00:00:00Z'};
      _closed = {2};
      await _start(tester);
      await tester.tap(find.text('찜'));
      await tester.pumpAndSettle();
      expect(find.text('준비중'), findsOneWidget);
      await tester.tap(find.text('영업중'));
      await tester.pumpAndSettle();
      expect(find.text('영업중인 매장이 없습니다.'), findsOneWidget);
    });
  });

  testWidgets('매장 카드는 화면 가까이 온 것만 사진을 받는다', (tester) async {
    _photos = true;
    _searchStores = [for (var i = 1; i <= 10; i++) _store(i, '$i호점')];
    await _start(tester);
    await _openSearch(tester);
    await _search(tester, '점');
    final photos = find.descendant(
      of: find.byType(SnapCards),
      matching: find.byType(AppPhoto),
    );
    // 보이는 두 장과 그 뒤 두 장.
    expect(photos, findsNWidgets(4));
    final cards = find.descendant(
      of: find.byType(SnapCards),
      matching: find.byType(Scrollable),
    );
    await tester.drag(cards.first, const Offset(-2000, 0));
    await tester.pumpAndSettle();
    expect(photos, findsNWidgets(10));
    // 되돌아가도 받은 사진은 그대로다.
    await tester.drag(cards.first, const Offset(2000, 0));
    await tester.pumpAndSettle();
    expect(photos, findsNWidgets(10));
  });

  testWidgets('목록을 세로로 끌 때만 키보드를 내린다', (tester) async {
    _searchStores = [for (var i = 1; i <= 8; i++) _store(i, '$i호점')];
    _searchMenus = [
      for (var i = 1; i <= 8; i++)
        {
          ..._store(i, '$i호점'),
          'menu': {'name': '라떼', 'priceAmount': 4000},
        },
    ];
    await _start(tester);
    await _openSearch(tester);
    await _search(tester, '점');
    bool focused() => tester.testTextInput.isVisible;
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(focused(), isTrue);
    final cards = find.descendant(
      of: find.byType(SnapCards),
      matching: find.byType(Scrollable),
    );
    await tester.drag(cards.first, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(focused(), isTrue);
    await tester.drag(find.text('매장'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(focused(), isFalse);
  });

  testWidgets('가로로 넘긴 매장 카드는 앱으로 돌아와 같은 위치를 다시 읽어도 그 자리다', (tester) async {
    _allowed();
    _searchStores = [for (var i = 1; i <= 8; i++) _store(i, '$i호점')];
    await _start(tester);
    await _openSearch(tester);
    await _search(tester, '점');
    final cards = find.descendant(
      of: find.byType(SnapCards),
      matching: find.byType(Scrollable),
    );
    double offset() =>
        tester.state<ScrollableState>(cards.first).position.pixels;
    await tester.drag(cards.first, const Offset(-300, 0));
    await tester.pumpAndSettle();
    final moved = offset();
    expect(moved, greaterThan(0));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(offset(), moved);
  });

  testWidgets('검색 화면에서 앱으로 돌아와도 4분이 지난 카드를 다시 받는다', (tester) async {
    var now = DateTime(2026, 12, 24, 12);
    storeCards.now = () => now;
    // 주소를 쓰는 중이라 돌아와도 위치를 다시 읽지 않는다. 홈 목록에 없는 점포라 홈이 대신 받지 않는다.
    SharedPreferences.setMockInitialValues({
      'place.address': '서울 중구 무교로 16',
      'place.lat': _lat,
      'place.lng': _lng,
    });
    _searchStores = [_store(2, '시청점')];
    await _start(tester);
    await _openSearch(tester);
    await _search(tester, '시청');
    bool fetched2(String c) => c.startsWith('/pickup/stores/cards?2');
    expect(_calls.where(fetched2), hasLength(1));
    now = now.add(const Duration(minutes: 5));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(_calls.where(fetched2), hasLength(2));
  });

  testWidgets('앱으로 돌아오면 4분이 지난 카드만 다시 받는다', (tester) async {
    var now = DateTime(2026, 12, 24, 12);
    storeCards.now = () => now;
    await _start(tester);
    int cardCalls() => _calls.where((c) => c.contains('/cards')).length;
    expect(cardCalls(), 1);

    Future<void> resume() async {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    now = now.add(const Duration(minutes: 1));
    await resume();
    expect(cardCalls(), 1);
    // 영업중 · 찜 수는 돌아올 때마다 다시 받는다.
    expect(_calls.where((c) => c == 'GET /pickup/stores'), hasLength(2));

    now = now.add(const Duration(minutes: 4));
    await resume();
    expect(cardCalls(), 2);
  });

  testWidgets('너비 320 에서 글자를 2배로 키워도 검색 · 찜이 넘치지 않는다', (tester) async {
    SharedPreferences.setMockInitialValues({
      'search.recent': ['아주 긴 최근 검색어 아메리카노 라떼', '커피'],
    });
    _searchStores = [_store(1, '무교점'), _store(2, '시청점')];
    _searchMenus = [
      {
        ..._store(2, '시청점'),
        'menu': {'name': '더블샷 아메리카노', 'priceAmount': 3500},
      },
    ];
    _mine = {1: '2026-12-20T00:00:00Z'};
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _start(tester);
    tester.view
      ..physicalSize = const Size(960, 1920)
      ..devicePixelRatio = 3;
    await tester.pumpAndSettle();
    await _openSearch(tester);
    expect(find.text('최근 검색어'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _search(tester, '점');
    expect(tester.takeException(), isNull);
    await tester.dragUntilVisible(
      find.text('이 메뉴를 파는 매장'),
      find.byType(CustomScrollView).last,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await appNav.back();
    await tester.pumpAndSettle();
    await tester.tap(find.text('찜'));
    await tester.pumpAndSettle();
    expect(find.text('검색 결과 1곳'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('검색의 섹션 개수는 99를 넘으면 「99+」, 홈은 그대로다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            SectionTitle('매장', count: 120, capped: true),
            SectionTitle('주변 점포', count: 120),
          ],
        ),
      ),
    );
    expect(find.text('99+'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
  });

  testWidgets('준비중 점포는 사진 위에 「준비중」, 사진이 없으면 글자만', (tester) async {
    Future<void> show({required bool open, String? image}) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StoreCardTile(
            StoreSummary(
              id: 1,
              name: '무교점',
              isOpen: open,
              orders: 0,
              favorites: 0,
            ),
            null,
            StoreCard.fromJson({
              'storeId': 1,
              'imageUrl': image,
              'menuNames': <String>[],
            }),
          ),
        ),
      ),
    );
    await show(open: false, image: 'http://t/a.jpg');
    expect(find.text('준비중'), findsOneWidget);
    expect(find.byType(AppPhoto), findsOneWidget);
    await show(open: false);
    expect(find.text('준비중'), findsOneWidget);
    expect(find.byType(AppPhoto), findsNothing);
    await show(open: true, image: 'http://t/a.jpg');
    expect(find.text('준비중'), findsNothing);
    expect(find.byType(AppPhoto), findsOneWidget);
  });

  testWidgets('검색어는 50자까지 들어간다', (tester) async {
    await _start(tester);
    await _openSearch(tester);
    await _search(tester, '가' * 60);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '가' * 50,
    );
    expect(await RecentSearches.load(), ['가' * 50]);
  });

  testWidgets('사진을 읽지 못해도 로그에 사진 주소를 기록하지 않는다', (tester) async {
    final logs = <String>[];
    final print = debugPrint;
    debugPrint = (m, {wrapWidth}) => logs.add('$m');
    const url = 'http://t/a.jpg?X-Amz-Signature=secret';
    try {
      await tester.pumpWidget(const MaterialApp(home: AppPhoto(url)));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    } finally {
      // 테스트가 끝나기 전에 되돌려야 한다(디버그 변수 검사).
      debugPrint = print;
    }
    expect(logs, isNotEmpty);
    expect(logs.where((l) => l.contains('secret')), isEmpty);
  });

  test('숨김으로 받은 점포도 4분이 지나면 다시 받는다', () async {
    var now = DateTime(2026, 12, 24, 12);
    storeCards.now = () => now;
    api = ApiClient('http://t', client: MockClient(_serve));
    _hiddenCards = {1};
    await storeCards.fetch([1]);
    expect(storeCards.hidden(1), isTrue);
    expect(storeCards.needs([1]), isFalse);
    now = now.add(const Duration(minutes: 5));
    expect(storeCards.hidden(1), isFalse);
    expect(storeCards.needs([1]), isTrue);
  });

  test('전송이 끝나기 전에 출발한 조회의 응답은 쓰지 않는다', () async {
    api = ApiClient(
      'http://t',
      accessToken: _token,
      client: MockClient(_serve),
    );
    favorites.seen([(id: 1, count: 28, fav: false)], since: favorites.version);
    _hold = Completer();
    favorites.toggle(1);
    // 보내는 중에 조회가 출발한다(서버는 아직 찜 전).
    final v = favorites.version;
    _hold!.complete();
    await pumpEventQueue();
    expect(favorites.isFav(1), isTrue);
    favorites.seen([(id: 1, count: 28, fav: false)], since: v);
    expect(favorites.isFav(1), isTrue);
    expect(favorites.count(1, 0), 29);
  });

  test('카드는 20곳씩 나눠 받는다', () async {
    api = ApiClient('http://t', client: MockClient(_serve));
    _calls.clear();
    await storeCards.fetch(List.generate(25, (i) => i + 1));
    expect(_calls, hasLength(2));
    expect(storeCards.has(25), isTrue);
  });
}
