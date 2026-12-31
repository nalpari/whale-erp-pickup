import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../api/api_client.dart';
import '../store/store_models.dart' show Json;
import 'location.dart';

/// 홈 목록에 쓰는 점포 하나의 간단한 값(`GET /pickup/stores`).
class StoreSummary {
  const StoreSummary({
    required this.id,
    required this.name,
    this.lat,
    this.lng,
    required this.isOpen,
    required this.orders,
    required this.favorites,
  });

  StoreSummary.fromJson(Json j)
    : id = j['storeId'] as int,
      name = j['name'] as String,
      lat = (j['latitude'] as num?)?.toDouble(),
      lng = (j['longitude'] as num?)?.toDouble(),
      isOpen = j['isOpen'] as bool,
      orders = j['orderCount'] as int,
      favorites = j['favoriteCount'] as int;

  final int id;
  final String name;
  final double? lat;
  final double? lng;
  final bool isOpen;
  final int orders;
  final int favorites;
}

/// 화면에 보일 20곳의 나머지 값(`GET /pickup/stores/cards`).
class StoreCard {
  StoreCard.fromJson(Json j)
    : id = j['storeId'] as int,
      address = j['address'] as String?,
      imageUrl = j['imageUrl'] as String?,
      menuNames = (j['menuNames'] as List).cast<String>();

  final int id;
  final String? address;
  final String? imageUrl;
  final List<String> menuNames;
}

class AddressItem {
  AddressItem.fromJson(Json j)
    : roadAddress = j['roadAddress'] as String,
      roadAddressBase = j['roadAddressBase'] as String,
      jibunAddress = j['jibunAddress'] as String,
      buildingName = j['buildingName'] as String;

  final String roadAddress;
  final String roadAddressBase;
  final String jibunAddress;
  final String buildingName;
}

enum StoreSort {
  near('가까운 순'),
  orders('주문많은 순'),
  favorites('찜 많은 순');

  const StoreSort(this.label);
  final String label;
}

/// 5km 안만 보인다(F-STRLST).
const nearLimit = 5000.0;

/// 기준 위치에서 점포까지의 직선거리(m). 위치나 점포 좌표가 없으면 null.
double? distanceTo(Place? place, StoreSummary s) =>
    place == null || s.lat == null || s.lng == null
    ? null
    : Geolocator.distanceBetween(place.lat, place.lng, s.lat!, s.lng!);

/// 「58m 도보 1분」 · 「1.2km 도보 18분」. 도보 60분이 넘으면 거리만(F-STRLST).
String distanceText(double meters) {
  final (:distance, :walk) = distanceParts(meters);
  return walk == null ? distance : '$distance $walk';
}

/// 거리(「58m」 · 「1.2km」)와 도보 시간(「도보 1분」, 60분이 넘으면 null)을 따로 준다. 장바구니는 두 줄로 보인다.
({String distance, String? walk}) distanceParts(double meters) {
  final m = meters.round();
  final d = m < 1000 ? '${m}m' : '${(meters / 1000).toStringAsFixed(1)}km';
  final walk = math.max(1, (meters / 67).ceil());
  return (distance: d, walk: walk > 60 ? null : '도보 $walk분');
}

/// 점포 주소에서 동 단위 주소를 뽑는다(F-STRLST).
/// 「서울 중구 무교로 16 (무교동)」 → 「중구 무교동」, 「경기 양평군 양서면 …」 → 「양평군 양서면」, 괄호가 없으면 「중구」.
String dongAddress(String address) {
  final paren = RegExp(r'\(([^)]*)\)\s*$').firstMatch(address);
  final words = address
      .substring(0, paren?.start ?? address.length)
      .trim()
      .split(RegExp(r'\s+'));
  // 첫 낱말은 시 · 도다. 그 뒤로 이어지는 시 · 군 · 구 가운데 마지막을 쓴다.
  var i = 1;
  while (i < words.length && RegExp(r'[시군구]$').hasMatch(words[i])) {
    i++;
  }
  final area = i > 1 ? words[i - 1] : words.first;
  final dong = paren?.group(1)!.split(',').first.trim() ?? '';
  // 법정동은 「무교동」 · 「을지로1가」 · 「세종로」처럼 동 · 가 · 로로 끝난다. 아니면 건물명이다.
  if (RegExp(r'[동가로]$').hasMatch(dong)) return '$area $dong';
  if (i < words.length && RegExp(r'[읍면]$').hasMatch(words[i])) {
    return '$area ${words[i]}';
  }
  return area;
}

/// 영업중 점포가 준비중 점포보다 앞이다. 홈 · 검색 · 즐겨찾기 정렬의 첫 기준이다.
int openFirst(StoreSummary a, StoreSummary b) =>
    a.isOpen == b.isOpen ? 0 : (a.isOpen ? -1 : 1);

/// 홈 목록에 보일 순서. 영업중 점포가 먼저이고, 기준 위치가 있으면 5km 안만, 없으면 거리 제한 없이 주문많은 순이다.
/// [StoreSort.near] 를 선택했어도 위치가 없으면 주문많은 순으로 보인다.
List<(StoreSummary, double?)> arrange(
  List<StoreSummary> stores, {
  required Place? place,
  required StoreSort sort,
  required bool openOnly,
}) {
  final rows = <(StoreSummary, double?)>[
    for (final s in stores)
      if (!openOnly || s.isOpen) (s, distanceTo(place, s)),
  ];
  // 좌표가 없는 점포는 5km 안인지 알 수 없어 위치가 있을 때 보이지 않는다.
  if (place != null) rows.removeWhere((r) => r.$2 == null || r.$2! > nearLimit);
  int byName((StoreSummary, double?) a, (StoreSummary, double?) b) =>
      a.$1.name.compareTo(b.$1.name);
  int byOrders((StoreSummary, double?) a, (StoreSummary, double?) b) {
    final c = b.$1.orders.compareTo(a.$1.orders);
    return c != 0 ? c : b.$1.favorites.compareTo(a.$1.favorites);
  }

  int byFavorites((StoreSummary, double?) a, (StoreSummary, double?) b) {
    final c = b.$1.favorites.compareTo(a.$1.favorites);
    return c != 0 ? c : b.$1.orders.compareTo(a.$1.orders);
  }

  final effective = place == null && sort == StoreSort.near
      ? StoreSort.orders
      : sort;
  rows.sort((a, b) {
    final open = openFirst(a.$1, b.$1);
    if (open != 0) return open;
    final c = switch (effective) {
      StoreSort.near => a.$2!.compareTo(b.$2!),
      StoreSort.orders => byOrders(a, b),
      StoreSort.favorites => byFavorites(a, b),
    };
    return c != 0 ? c : byName(a, b);
  });
  return rows;
}

/// 홈 · 검색 · 즐겨찾기가 함께 쓰는 카드. 사진 주소가 5분 뒤 만료되어 4분이 지난 카드는 다시 받는다.
class StoreCards {
  static const fresh = Duration(minutes: 4);

  /// 테스트에서 시각을 바꿔 끼운다.
  DateTime Function() now = DateTime.now;

  /// 요청했는데 응답에 없던 점포(그사이 숨겨짐)는 card 가 null 이다.
  final _got = <int, ({StoreCard? card, DateTime at})>{};

  bool has(int id) => _got.containsKey(id);

  /// 숨김도 4분이 지나면 다시 받는다(그사이 다시 보이게 됐을 수 있다).
  bool hidden(int id) => has(id) && _got[id]!.card == null && !_old(id);

  /// [초기화] 때 숨김 기록을 비워 바로 다시 받게 한다.
  void forgetHidden() => _got.removeWhere((_, v) => v.card == null);
  StoreCard? operator [](int id) => _got[id]?.card;

  /// [ids] 가운데 받지 않았거나 오래된 것을 20곳씩 받는다. 실패하면 [ApiException].
  Future<void> fetch(Iterable<int> ids) async {
    final stale = ids.where(_old).toList();
    for (var i = 0; i < stale.length; i += 20) {
      final part = stale.sublist(i, math.min(i + 20, stale.length));
      final got = {for (final c in await HomeApi.cards(part)) c.id: c};
      for (final id in part) {
        _got[id] = (card: got[id], at: now());
      }
    }
  }

  bool _old(int id) => !has(id) || now().difference(_got[id]!.at) > fresh;

  /// [ids] 가운데 다시 받아야 하는 것이 있는지.
  bool needs(Iterable<int> ids) => ids.any(_old);
}

/// 테스트에서 시험마다 새로 만든다.
var storeCards = StoreCards();

/// 서버 응답을 읽는다. 모양이 다르면 원인을 보고하고 실패 안내로 바꾼다.
Future<T> parsed<T>(
  String label,
  Future<Object?> Function() send,
  T Function(Json) parse,
) async {
  try {
    return parse((await send())! as Json);
  } on ApiException {
    rethrow;
  } catch (e, st) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: e,
        stack: st,
        library: 'api',
        context: ErrorDescription(label),
      ),
    );
    throw const ApiException(0, ApiClient.failMessage);
  }
}

/// `{ items: [...] }` 의 items.
List<T> items<T>(Json j, T Function(Json) parse) => [
  for (final i in j['items'] as List) parse(i as Json),
];

abstract final class HomeApi {
  static Future<List<StoreSummary>> stores() => parsed(
    'GET /pickup/stores',
    () => api.get('/pickup/stores'),
    (j) => items(j, StoreSummary.fromJson),
  );

  /// 한 번에 20곳까지.
  static Future<List<StoreCard>> cards(List<int> ids) => parsed(
    'GET /pickup/stores/cards',
    () => api.get(
      '/pickup/stores/cards',
      query: {'ids': (ids.toList()..sort()).join(',')},
    ),
    (j) => items(j, StoreCard.fromJson),
  );

  static Future<({List<AddressItem> items, int total})> searchAddress(
    String keyword,
    int page,
  ) => parsed(
    'POST /pickup/addresses/search',
    () => api.post('/pickup/addresses/search', {
      'keyword': keyword,
      'page': page,
    }, show503: true),
    (j) => (items: items(j, AddressItem.fromJson), total: j['total'] as int),
  );

  static Future<({double lat, double lng})> coordinates(AddressItem a) =>
      parsed(
        'POST /pickup/addresses/coordinates',
        () => api.post('/pickup/addresses/coordinates', {
          if (a.roadAddressBase.isNotEmpty) 'roadAddress': a.roadAddressBase,
          if (a.jibunAddress.isNotEmpty) 'jibunAddress': a.jibunAddress,
        }, show503: true),
        (j) => (
          lat: (j['latitude'] as num).toDouble(),
          lng: (j['longitude'] as num).toDouble(),
        ),
      );
}
