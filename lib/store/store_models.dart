import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../widgets/badges.dart';

/// 점포 화면 셋(점포 메인 · 점포 정보 · 메뉴 상세)이 받는 값. 바로 연 화면의 ← 도 같은 값으로 점포 메인을 연다.
typedef StoreArgs = ({int storeId, int? productId});

typedef Json = Map<String, dynamic>;

List<MenuBadge> _badges(Object? list) => [
  for (final b in list! as List)
    (name: (b as Json)['name'] as String, color: b['color'] as String),
];

typedef Notice = ({String content});

Notice? _notice(Object? j) =>
    j == null ? null : (content: (j as Json)['content'] as String);

/// 점포 메인 머리(API `GET /pickup/stores/:id`).
class StoreHead {
  StoreHead.fromJson(Json j)
    : name = j['name'] as String,
      introduction = j['introduction'] as String?,
      notice = _notice(j['notice']),
      images = [
        for (final i in j['images'] as List) (i as Json)['url'] as String?,
      ],
      isOpen = j['isOpen'] as bool,
      orderCount = j['orderCount'] as int,
      favoriteCount = j['favoriteCount'] as int,
      isFavorite = j['isFavorite'] as bool;

  final String name;
  final String? introduction;
  final Notice? notice;
  final List<String?> images;
  final bool isOpen;
  final int orderCount;
  final int favoriteCount;
  final bool isFavorite;
}

/// 메뉴 목록 한 줄.
class MenuItem {
  MenuItem.fromJson(Json j)
    : productId = j['productId'] as int,
      name = j['name'] as String,
      description = j['description'] as String?,
      imageUrl = j['imageUrl'] as String?,
      priceAmount = j['priceAmount'] as int,
      listPriceAmount = j['listPriceAmount'] as int?,
      isSoldOut = j['isSoldOut'] as bool,
      badges = _badges(j['badges']);

  final int productId;
  final String name;
  final String? description;
  final String? imageUrl;
  final int priceAmount;

  /// 취소선 판매가 — 프로모션 가격이 더 쌀 때만 있다(SMN-04).
  final int? listPriceAmount;
  final bool isSoldOut;
  final List<MenuBadge> badges;
}

typedef MenuGroup = ({String name, List<MenuItem> menus});

List<MenuItem> _menus(Object? list) => [
  for (final m in list! as List) MenuItem.fromJson(m as Json),
];

/// 1단계 분류(탭) 하나 — 바로 배정한 메뉴와 2단계 분류 묶음.
class MenuSection {
  MenuSection.fromJson(Json j)
    : id = j['categoryId'] as int,
      name = j['name'] as String,
      menus = _menus(j['menus']),
      groups = [
        for (final g in j['groups'] as List)
          (name: (g as Json)['name'] as String, menus: _menus(g['menus'])),
      ];

  final int id;
  final String name;
  final List<MenuItem> menus;
  final List<MenuGroup> groups;
}

/// 점포 메인 메뉴 목록(API `GET /pickup/stores/:id/menus`).
class StoreMenus {
  StoreMenus.fromJson(Json j)
    : sections = [
        for (final s in j['sections'] as List) MenuSection.fromJson(s as Json),
      ],
      uncategorized = _menus(j['uncategorized']);

  final List<MenuSection> sections;

  /// 분류를 쓰지 않는 상품 리스트의 메뉴 — 탭 없이 한 목록(SMN-03).
  final List<MenuItem> uncategorized;

  bool get isEmpty => sections.isEmpty && uncategorized.isEmpty;
}

/// 요일 하나의 영업시간.
class DayHours {
  const DayHours({
    required this.day,
    this.isRegularHoliday = false,
    this.openTime,
    this.closeTime,
    this.isOpen24Hours = false,
    this.closesNextDay = false,
  });

  DayHours.fromJson(Json j)
    : day = j['dayOfWeek'] as String,
      isRegularHoliday = j['isRegularHoliday'] as bool,
      openTime = j['openTime'] as String?,
      closeTime = j['closeTime'] as String?,
      isOpen24Hours = j['isOpen24Hours'] as bool,
      closesNextDay = j['closesNextDay'] as bool;

  /// MON ~ SUN
  final String day;
  final bool isRegularHoliday;
  final String? openTime;
  final String? closeTime;
  final bool isOpen24Hours;
  final bool closesNextDay;
}

typedef TimeRange = ({String start, String end});

TimeRange? _range(Object? j) => j == null
    ? null
    : (start: (j as Json)['startTime'] as String, end: j['endTime'] as String);

/// 점포 정보(API `GET /pickup/stores/:id/info`).
class StoreInfo {
  StoreInfo.fromJson(Json j)
    : storeId = j['storeId'] as int,
      name = j['name'] as String,
      ceoName = j['bizCeoName'] as String?,
      bizNumber = j['bizRegistrationNumber'] as String?,
      address = j['address'] as String?,
      latitude = (j['latitude'] as num?)?.toDouble(),
      longitude = (j['longitude'] as num?)?.toDouble(),
      phone = j['phone'] as String?,
      hours = [
        for (final h in j['businessHours'] as List)
          DayHours.fromJson(h as Json),
      ],
      weekdayBreak = _range((j['breakTimes'] as Json)['weekday']),
      weekendBreak = _range((j['breakTimes'] as Json)['weekend']),
      introduction = j['introduction'] as String?,
      notice = _notice(j['notice']),
      amenities = [
        for (final a in j['amenities'] as List) (a as Json)['label'] as String,
      ],
      snsUrl = j['snsUrl'] as String?,
      minPickupMinutes = j['minPickupMinutes'] as int?;

  final int storeId;
  final String name;
  final String? ceoName;
  final String? bizNumber;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? phone;
  final List<DayHours> hours;
  final TimeRange? weekdayBreak;
  final TimeRange? weekendBreak;
  final String? introduction;
  final Notice? notice;

  /// 편의시설 한글 이름(목록 순서).
  final List<String> amenities;
  final String? snsUrl;

  /// 점포의 지금 도착 최소 시간(분). 장바구니가 여섯 칸 중 이 값 이상만 보인다(F-PCKREQ). 옛 서버면 null.
  final int? minPickupMinutes;
}

/// 옵션 하나.
class MenuOption {
  const MenuOption({
    required this.id,
    required this.name,
    this.extraPriceAmount = 0,
    this.maxQuantity,
    this.defaultQuantity,
    this.isDefault = false,
    this.isSoldOut = false,
  });

  MenuOption.fromJson(Json j)
    : id = j['productOptionId'] as int,
      name = j['name'] as String,
      extraPriceAmount = j['extraPriceAmount'] as int,
      maxQuantity = j['maxQuantity'] as int?,
      defaultQuantity = j['defaultQuantity'] as int?,
      isDefault = j['isDefault'] as bool,
      isSoldOut = j['isSoldOut'] as bool;

  final int id;
  final String name;
  final int extraPriceAmount;

  /// 있으면 수량을 선택하는 옵션이고 그 값이 최대 수량이다.
  final int? maxQuantity;

  /// 메뉴 가격에 든 기본 수량(MNU-07).
  final int? defaultQuantity;
  final bool isDefault;
  final bool isSoldOut;
}

class OptionSet {
  const OptionSet({
    required this.name,
    required this.options,
    this.isRequired = false,
    this.isMultiple = false,
  });

  OptionSet.fromJson(Json j)
    : name = j['name'] as String,
      isRequired = j['isRequired'] as bool,
      isMultiple = j['isMultiple'] as bool,
      options = [
        for (final o in j['options'] as List) MenuOption.fromJson(o as Json),
      ];

  final String name;
  final bool isRequired;

  /// 체크박스, 아니면 라디오.
  final bool isMultiple;
  final List<MenuOption> options;
}

/// 메뉴 상세(API `GET /pickup/stores/:id/menus/:productId`).
class MenuDetail {
  MenuDetail.fromJson(Json j)
    : name = j['name'] as String,
      description = j['description'] as String?,
      imageUrl = j['imageUrl'] as String?,
      badges = _badges(j['badges']),
      priceAmount = j['priceAmount'] as int,
      listPriceAmount = j['listPriceAmount'] as int?,
      isSoldOut = j['isSoldOut'] as bool,
      isOpen = j['isOpen'] as bool,
      optionSets = [
        for (final s in j['optionSets'] as List) OptionSet.fromJson(s as Json),
      ];

  final String name;
  final String? description;
  final String? imageUrl;
  final List<MenuBadge> badges;
  final int priceAmount;
  final int? listPriceAmount;
  final bool isSoldOut;
  final bool isOpen;
  final List<OptionSet> optionSets;
}

/// 점포 화면 API. 무엇이 실패하든 화면에는 ApiException 만 올라간다 — 응답 모양 오류 등은 status 0 으로 바꾸고 원인을 보고한다.
abstract final class StoreApi {
  static Future<T> _read<T>(String path, T Function(Json) parse) async {
    try {
      return parse((await api.get(path))! as Json);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: e,
          stack: st,
          library: 'StoreApi',
          context: ErrorDescription('GET $path'),
        ),
      );
      throw const ApiException(0, ApiClient.failMessage);
    }
  }

  static Future<StoreHead> head(int storeId) =>
      _read('/pickup/stores/$storeId', StoreHead.fromJson);

  static Future<StoreMenus> menus(int storeId) =>
      _read('/pickup/stores/$storeId/menus', StoreMenus.fromJson);

  static Future<StoreInfo> info(int storeId) =>
      _read('/pickup/stores/$storeId/info', StoreInfo.fromJson);

  static Future<MenuDetail> menu(int storeId, int productId) =>
      _read('/pickup/stores/$storeId/menus/$productId', MenuDetail.fromJson);
}
