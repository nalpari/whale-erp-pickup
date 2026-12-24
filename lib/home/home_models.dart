import 'dart:math' as math;

import 'package:flutter/foundation.dart';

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
  near('가까운순'),
  orders('주문많은 순'),
  favorites('찜 많은 순');

  const StoreSort(this.label);
  final String label;
}

/// 5km 안만 보인다(F-STRLST).
const nearLimit = 5000.0;

/// 직선거리(m).
double distance(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// 「58m 도보 1분」 · 「1.2km 도보 18분」. 도보 60분이 넘으면 거리만(F-STRLST).
String distanceText(double meters) {
  final d = meters < 1000
      ? '${meters.round()}m'
      : '${(meters / 1000).toStringAsFixed(1)}km';
  final walk = math.max(1, (meters / 67).ceil());
  return walk > 60 ? d : '$d 도보 $walk분';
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

/// 홈 목록에 보일 순서. 기준 위치가 있으면 5km 안만, 없으면 거리 제한 없이 주문많은 순이다.
/// [StoreSort.near] 를 선택했어도 위치가 없으면 주문많은 순으로 보인다.
List<(StoreSummary, double?)> arrange(
  List<StoreSummary> stores, {
  required Place? place,
  required StoreSort sort,
  required bool openOnly,
}) {
  final rows = <(StoreSummary, double?)>[
    for (final s in stores)
      if (!openOnly || s.isOpen)
        (
          s,
          place == null || s.lat == null || s.lng == null
              ? null
              : distance(place.lat, place.lng, s.lat!, s.lng!),
        ),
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
    final c = switch (effective) {
      StoreSort.near => a.$2!.compareTo(b.$2!),
      StoreSort.orders => byOrders(a, b),
      StoreSort.favorites => byFavorites(a, b),
    };
    return c != 0 ? c : byName(a, b);
  });
  return rows;
}

abstract final class HomeApi {
  static Future<T> _call<T>(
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
          library: 'HomeApi',
          context: ErrorDescription(label),
        ),
      );
      throw const ApiException(0, ApiClient.failMessage);
    }
  }

  static List<T> _items<T>(Json j, T Function(Json) parse) => [
    for (final i in j['items'] as List) parse(i as Json),
  ];

  static Future<List<StoreSummary>> stores() => _call(
    'GET /pickup/stores',
    () => api.get('/pickup/stores'),
    (j) => _items(j, StoreSummary.fromJson),
  );

  /// 한 번에 20곳까지.
  static Future<List<StoreCard>> cards(List<int> ids) => _call(
    'GET /pickup/stores/cards',
    () => api.get('/pickup/stores/cards', query: {'ids': ids.join(',')}),
    (j) => _items(j, StoreCard.fromJson),
  );

  static Future<({List<AddressItem> items, int total})> searchAddress(
    String keyword,
    int page,
  ) => _call(
    'POST /pickup/addresses/search',
    () => api.post('/pickup/addresses/search', {
      'keyword': keyword,
      'page': page,
    }),
    (j) => (items: _items(j, AddressItem.fromJson), total: j['total'] as int),
  );

  static Future<({double lat, double lng})> coordinates(AddressItem a) => _call(
    'POST /pickup/addresses/coordinates',
    () => api.post('/pickup/addresses/coordinates', {
      if (a.roadAddressBase.isNotEmpty) 'roadAddress': a.roadAddressBase,
      if (a.jibunAddress.isNotEmpty) 'jibunAddress': a.jibunAddress,
    }),
    (j) => (
      lat: (j['latitude'] as num).toDouble(),
      lng: (j['longitude'] as num).toDouble(),
    ),
  );
}
