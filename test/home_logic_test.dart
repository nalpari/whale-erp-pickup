import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/home/home_models.dart';
import 'package:pickup/home/location.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 서울시청 근처. 위도 0.009 ≈ 1km.
const _here = Place.current(37.5665, 126.9780);

StoreSummary _s(
  int id,
  String name, {
  double? km,
  bool open = true,
  int orders = 0,
  int favorites = 0,
}) => StoreSummary(
  id: id,
  name: name,
  lat: km == null ? null : _here.lat + km * 0.009,
  lng: km == null ? null : _here.lng,
  isOpen: open,
  orders: orders,
  favorites: favorites,
);

List<String> _names(List<(StoreSummary, double?)> rows) => [
  for (final r in rows) r.$1.name,
];

void main() {
  test('도보 시간은 분당 67m 로 올림, 최소 1분, 60분이 넘으면 거리만(F-STRLST)', () {
    expect(distanceText(58), '58m 도보 1분');
    expect(distanceText(580), '580m 도보 9분');
    expect(distanceText(1200), '1.2km 도보 18분');
    expect(distanceText(0), '0m 도보 1분');
    expect(distanceText(4020), '4.0km 도보 60분');
    expect(distanceText(4100), '4.1km');
  });

  test('동 단위 주소(F-STRLST)', () {
    expect(dongAddress('서울 중구 무교로 16 (무교동)'), '중구 무교동');
    expect(dongAddress('서울특별시 중구 을지로 1 (을지로1가, 무슨빌딩)'), '중구 을지로1가');
    expect(dongAddress('경기 성남시 분당구 판교역로 166 (백현동)'), '분당구 백현동');
    expect(dongAddress('서울 종로구 세종대로 175 (세종로)'), '종로구 세종로');
    expect(dongAddress('서울 중구 무교로 16 (무슨아파트)'), '중구');
    expect(dongAddress('경기도 양평군 양서면 양수로 1'), '양평군 양서면');
    expect(dongAddress('서울 중구 무교로 16'), '중구');
    expect(dongAddress('세종특별자치시 한누리대로 2130 (보람동)'), '세종특별자치시 보람동');
  });

  group('목록 순서(F-STRLST)', () {
    final stores = [
      _s(1, '가까운', km: 0.3, orders: 1, favorites: 9),
      _s(2, '중간', km: 1.2, orders: 9, favorites: 1),
      _s(3, '먼', km: 6, orders: 99, favorites: 99),
      _s(4, '좌표없음', orders: 50),
      _s(5, '닫힘', km: 2, open: false, orders: 9, favorites: 1),
    ];

    test('위치가 있으면 5km 안만, 좌표가 없는 점포도 뺀다', () {
      final rows = arrange(
        stores,
        place: _here,
        sort: StoreSort.near,
        openOnly: false,
      );
      expect(_names(rows), ['가까운', '중간', '닫힘']);
      expect(rows.first.$2, closeTo(300, 5));
    });

    test('주문많은 순은 찜 수 · 이름 순으로 가른다', () {
      final rows = arrange(
        stores,
        place: _here,
        sort: StoreSort.orders,
        openOnly: false,
      );
      // 준비중인 닫힘은 주문 · 찜이 중간과 같아도 영업중 뒤다.
      expect(_names(rows), ['중간', '가까운', '닫힘']);
    });

    test('찜 많은 순', () {
      final rows = arrange(
        stores,
        place: _here,
        sort: StoreSort.favorites,
        openOnly: false,
      );
      expect(_names(rows), ['가까운', '중간', '닫힘']);
    });

    test('위치가 없으면 거리 제한 없이 주문많은 순 > 찜 > 이름, 거리는 없다', () {
      final rows = arrange(
        stores,
        place: null,
        sort: StoreSort.near,
        openOnly: false,
      );
      expect(_names(rows), ['먼', '좌표없음', '중간', '가까운', '닫힘']);
      expect(rows.every((r) => r.$2 == null), isTrue);
    });

    test('어느 정렬이든 영업중이 먼저, 같은 상태끼리는 그 정렬 순서다', () {
      final mixed = [
        _s(11, '준비가', km: 0.1, open: false, orders: 5, favorites: 1),
        _s(12, '영업다', km: 0.9, orders: 5, favorites: 1),
        _s(13, '준비나', km: 0.5, open: false, orders: 7, favorites: 7),
        _s(14, '영업가', km: 0.4, orders: 9, favorites: 0),
        _s(15, '영업나', km: 2.5, orders: 5, favorites: 3),
        _s(16, '준비다', km: 3, open: false, orders: 1, favorites: 9),
        // 영업다와 주문 · 찜이 같아 이름으로 가른다.
        _s(17, '영업라', km: 0.2, orders: 5, favorites: 1),
      ];
      for (final place in [_here, null]) {
        for (final sort in StoreSort.values) {
          List<String> run(List<StoreSummary> s) =>
              _names(arrange(s, place: place, sort: sort, openOnly: false));
          final rows = run(mixed);
          final open = run([
            for (final s in mixed)
              if (s.isOpen) s,
          ]);
          final ready = run([
            for (final s in mixed)
              if (!s.isOpen) s,
          ]);
          expect(rows, [...open, ...ready], reason: '$place $sort');
          expect(open, hasLength(4));
        }
      }
      // 영업중끼리도 정렬을 따른다: 가까운순이면 영업라(0.2) · 영업가(0.4) · 영업다(0.9) · 영업나(2.5).
      expect(
        _names(
          arrange(mixed, place: _here, sort: StoreSort.near, openOnly: false),
        ),
        ['영업라', '영업가', '영업다', '영업나', '준비가', '준비나', '준비다'],
      );
      // 주문 · 찜이 같은 영업다 · 영업라는 이름 순이다.
      expect(
        _names(
          arrange(mixed, place: _here, sort: StoreSort.orders, openOnly: false),
        ).take(4),
        ['영업가', '영업나', '영업다', '영업라'],
      );
    });

    test('[영업중]이면 준비중 점포를 뺀다', () {
      final rows = arrange(
        stores,
        place: _here,
        sort: StoreSort.near,
        openOnly: true,
      );
      expect(_names(rows), ['가까운', '중간']);
    });
  });

  group('기기의 위치기반서비스 동의(MBR-46)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('동의하면 지금 약관 버전으로 남기고, 철회하면 확인자료만 파기한다', () async {
      expect(await LocationStore.agreed(), isFalse);
      await LocationStore.agree();
      expect(await LocationStore.agreed(), isTrue);
      await LocationStore.record();
      final r = jsonDecode((await LocationStore.records()).single) as Map;
      expect(r.keys, unorderedEquals(['at', 'method', 'purpose']));

      await LocationStore.withdraw();
      expect(await LocationStore.agreed(), isFalse);
      expect(await LocationStore.records(), isEmpty);
      final p = await SharedPreferences.getInstance();
      expect(p.getString('location.agreedAt'), isNotNull);
      expect(p.getString('location.withdrawnAt'), isNotNull);
    });

    test('약관 버전이 바뀌면 동의하지 않은 것으로 보고 다시 묻는다', () async {
      SharedPreferences.setMockInitialValues({
        'location.agreed': true,
        'location.version': '이전 버전',
      });
      expect(await LocationStore.agreed(), isFalse);
      await LocationStore.agree();
      expect(await LocationStore.agreed(), isTrue);
    });

    test('주소는 마지막 하나만 저장한다', () async {
      await LocationStore.saveAddress(const Place.address('가 주소', 1, 2));
      await LocationStore.saveAddress(const Place.address('나 주소', 3, 4));
      final p = await LocationStore.savedAddress();
      expect((p!.address, p.lat, p.lng), ('나 주소', 3.0, 4.0));
    });
  });
}
