import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 기준 위치(F-LOCSET). 현재 위치 좌표는 메모리에만 있고 서버로 보내지 않는다(MBR-46).
class Place {
  const Place.current(this.lat, this.lng, {this.approx = false})
    : address = null;
  const Place.address(String this.address, this.lat, this.lng) : approx = false;

  final double lat;
  final double lng;

  /// 정한 주소. 현재 위치면 null.
  final String? address;

  /// 정확한 위치를 허용하지 않아 대략적인 현재 위치다(iOS 정확한 위치 끔 · Android 대략적 위치).
  final bool approx;

  bool get isCurrent => address == null;
}

/// 기기 위치. 테스트에서 바꿔 끼운다.
class DeviceLocation {
  const DeviceLocation();

  /// 확인하지 못하면 꺼진 것으로 본다(현재 위치를 쓰지 않고 주소로 대신한다).
  Future<bool> serviceOn() =>
      _guard(Geolocator.isLocationServiceEnabled(), false, 'serviceOn');
  Future<LocationPermission> permission() => _guard(
    Geolocator.checkPermission(),
    LocationPermission.unableToDetermine,
    'permission',
  );
  Future<LocationPermission> request() => Geolocator.requestPermission();
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  static Future<T> _guard<T>(Future<T> call, T fallback, String label) async {
    try {
      return await call;
    } catch (e, st) {
      reportLocationError(e, st, 'DeviceLocation.$label');
      return fallback;
    }
  }

  /// 정확한 위치를 허용하지 않았는지.
  Future<bool> approximate() async =>
      await _guard(
        Geolocator.getLocationAccuracy(),
        LocationAccuracyStatus.precise,
        'approximate',
      ) ==
      LocationAccuracyStatus.reduced;

  static const channelName = 'kr.co.whaleerp.pickup/location';
  static const _channel = MethodChannel(channelName);
  static const _limit = Duration(seconds: 10);

  /// 읽지 못하면 null(실내 · 지하 등). 대략적인 위치도 받은 그대로 쓴다.
  Future<({double lat, double lng})?> read() async {
    if (defaultTargetPlatform == TargetPlatform.android &&
        await _guard(_channel.invokeMethod<bool>('legacy'), false, 'legacy') ==
            true) {
      return _legacyRead();
    }
    try {
      final p = await Geolocator.getCurrentPosition(
        // Android 는 Google 위치 정확도 켜기 창을 띄우지 않게 기기 위치 API 를 바로 쓴다.
        locationSettings: defaultTargetPlatform == TargetPlatform.android
            ? AndroidSettings(forceLocationManager: true, timeLimit: _limit)
            : const LocationSettings(timeLimit: _limit),
      );
      return (lat: p.latitude, lng: p.longitude);
    } on TimeoutException {
      return null; // 실내 · 지하
    } on LocationServiceDisabledException {
      return null;
    } on PermissionDeniedException {
      return null; // 확인과 읽기 사이에 권한을 껐다
    } catch (e, st) {
      reportLocationError(e, st, 'DeviceLocation.read');
      return null;
    }
  }

  /// Android 11 이하: geolocator 는 GPS 가 켜져 있으면 GPS 만 써서 실내에서 자주 못 읽는다.
  /// 앱 코드(MainActivity)가 GPS 와 NETWORK 에 함께 청해 먼저 온 값을 준다. 저장된 지난 위치는 쓰지 않는다.
  Future<({double lat, double lng})?> _legacyRead() async {
    try {
      final r = await _channel.invokeMapMethod<String, double>('read', {
        'timeoutMs': _limit.inMilliseconds,
      });
      return r == null ? null : (lat: r['lat']!, lng: r['lng']!);
    } catch (e, st) {
      reportLocationError(e, st, 'DeviceLocation.legacyRead');
      return null;
    }
  }
}

DeviceLocation deviceLocation = const DeviceLocation();

/// 위치 실패는 화면을 막지 않고 마지막 주소로 넘어가지만, 예상하지 못한 원인은 보고한다.
void reportLocationError(Object e, StackTrace st, String where) =>
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: e,
        stack: st,
        library: 'location',
        context: ErrorDescription(where),
      ),
    );

bool granted(LocationPermission p) =>
    p == LocationPermission.always || p == LocationPermission.whileInUse;

/// 기기에 저장하는 위치 관련 값: 비회원의 위치기반서비스 동의 · 확인자료 · 마지막에 정한 주소.
abstract final class LocationStore {
  static const _agreed = 'location.agreed';
  static const _version = 'location.version';
  static const _agreedAt = 'location.agreedAt';
  static const _withdrawnAt = 'location.withdrawnAt';
  static const _paused = 'location.paused';
  static const _records = 'location.records';
  static const _history = 'location.history';
  static const _offered = 'location.offered';
  static const _memberRecords = 'location.memberRecords';

  static const _unsavedWithdrawal = 'location.unsavedWithdrawal';

  /// 회원마다 따로 저장하는 키. 이메일은 저장하지 않고 짧은 값(FNV-1a)으로 바꾼다.
  static String _memberKey(String key, String member) =>
      '$key.${member.codeUnits.fold(0x811c9dc5, (h, c) => ((h ^ c) * 0x01000193) & 0xffffffff)}';

  /// 확인자료는 비회원 · 회원마다 따로 저장한다.
  static String _recordsOf(String? member) =>
      member == null ? _records : _memberKey(_memberRecords, member);
  static const _address = 'place.address';
  static const _lat = 'place.lat';
  static const _lng = 'place.lng';

  static Future<SharedPreferences> get _prefs =>
      SharedPreferences.getInstance();

  /// 비회원이 동의한 약관 버전. 동의하지 않았거나 철회했으면 null 이다.
  static Future<String?> agreedVersion() async {
    final p = await _prefs;
    return (p.getBool(_agreed) ?? false) ? p.getString(_version) : null;
  }

  static Future<DateTime> agree(String version) async {
    final p = await _prefs;
    final at = DateTime.now();
    await p.setBool(_agreed, true);
    await p.setString(_version, version);
    await p.setString(_agreedAt, at.toIso8601String());
    await p.remove(_offered);
    await _log(p, '동의');
    return at;
  }

  /// 이 기기의 동의를 계정에도 적용할지 물었는지. 비회원이 다시 동의하면 다시 묻는다.
  static Future<bool> offered() async =>
      (await _prefs).getBool(_offered) ?? false;

  static Future<void> setOffered() async =>
      (await _prefs).setBool(_offered, true);

  /// 동의 · 철회 내력. 다시 동의해도 앞의 기록을 덮지 않는다.
  static Future<void> _log(SharedPreferences p, String action) =>
      p.setStringList(_history, [
        ...?p.getStringList(_history),
        jsonEncode({
          'at': DateTime.now().toIso8601String(),
          'action': action,
          'version': p.getString(_version),
        }),
      ]);

  static Future<List<String>> history() async =>
      (await _prefs).getStringList(_history) ?? const [];

  /// 일시 중지: 동의는 그대로이고 위치를 읽지 않는다. 앱을 다시 열어도 이어진다.
  static Future<bool> paused() async =>
      (await _prefs).getBool(_paused) ?? false;

  static Future<void> setPaused(bool value) async =>
      (await _prefs).setBool(_paused, value);

  /// 동의 기록(철회 시각)은 지우지 않고 확인자료만 파기한다(MBR-46).
  /// 회원의 철회에 딸린 것이면 [keepPaused] 로 일시 중지를 유지하고, 서버에 저장한 뒤 [clearRecords] 가 푼다.
  static Future<DateTime> withdraw({bool keepPaused = false}) async {
    final p = await _prefs;
    final at = DateTime.now();
    await p.setBool(_agreed, false);
    await p.setString(_withdrawnAt, at.toIso8601String());
    await p.remove(_records);
    if (!keepPaused) await p.remove(_paused);
    await _log(p, '철회');
    return at;
  }

  /// 회원의 철회를 서버에 저장하지 못했는지. 서버에는 동의로 되어 있어도 이 기기에서는 위치를 읽지 않는다.
  static Future<bool> unsavedWithdrawal(String member) async =>
      (await _prefs).getBool(_memberKey(_unsavedWithdrawal, member)) ?? false;

  static Future<void> setUnsavedWithdrawal(String member, bool value) async {
    final p = await _prefs;
    final key = _memberKey(_unsavedWithdrawal, member);
    value ? await p.setBool(key, true) : await p.remove(key);
  }

  /// 동의를 철회했다. [member] 로 쓴 확인자료를 파기하고 일시 중지를 푼다. null 이면 비회원의 확인자료만 파기한다.
  static Future<void> clearRecords(String? member) async {
    final p = await _prefs;
    await p.remove(_recordsOf(member));
    if (member != null) await p.remove(_paused);
  }

  /// 회원 탈퇴: 동의 기록과 확인자료를 모두 파기하고(MBR-37) 마지막 주소도 지운다(F-WTHDRW).
  static Future<void> purge() async {
    final p = await _prefs;
    for (final key in [
      _agreed,
      _version,
      _agreedAt,
      _withdrawnAt,
      _paused,
      _records,
      _history,
      _offered,
      _address,
      _lat,
      _lng,
      ...p.getKeys().where((k) => k.startsWith(_memberRecords)),
    ]) {
      await p.remove(key);
    }
  }

  /// 위치를 읽을 때마다 남기는 확인자료. 좌표는 넣지 않는다.
  /// ponytail: 개수 · 보관 기간 제한 없음, 정해지면 넣는다.
  static Future<void> record({String? member}) async {
    final p = await _prefs;
    final key = _recordsOf(member);
    await p.setStringList(key, [
      ...?p.getStringList(key),
      jsonEncode({
        'at': DateTime.now().toIso8601String(),
        'method': '기기 위치',
        'purpose': '주변 매장 찾기',
      }),
    ]);
  }

  static Future<List<String>> records({String? member}) async =>
      (await _prefs).getStringList(_recordsOf(member)) ?? const [];

  /// 저장값이 깨졌으면 없는 것으로 본다.
  static Future<Place?> savedAddress() async {
    final p = await _prefs;
    try {
      final a = p.getString(_address);
      final lat = (p.get(_lat) as num?)?.toDouble();
      final lng = (p.get(_lng) as num?)?.toDouble();
      if (a == null || lat == null || lng == null) return null;
      return Place.address(a, lat, lng);
    } catch (e, st) {
      reportLocationError(e, st, 'savedAddress');
      return null;
    }
  }

  /// 기기에는 마지막 주소 하나만 저장한다(F-LOCSET).
  static Future<void> saveAddress(Place place) async {
    final p = await _prefs;
    await p.setString(_address, place.address!);
    await p.setDouble(_lat, place.lat);
    await p.setDouble(_lng, place.lng);
  }
}
