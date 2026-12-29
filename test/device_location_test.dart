import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pickup/home/location.dart';

/// geolocator 경로가 불렸는지만 본다.
class _Geo extends GeolocatorPlatform {
  int reads = 0;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    reads++;
    return Position(
      latitude: 1,
      longitude: 2,
      timestamp: DateTime(2026),
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(DeviceLocation.channelName);
  late _Geo geo;
  late List<String> calls;
  bool legacy = true;
  Object? reply;

  setUp(() {
    geo = _Geo();
    GeolocatorPlatform.instance = geo;
    calls = [];
    legacy = true;
    reply = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          if (call.method == 'legacy') return legacy;
          if (reply is PlatformException) throw reply!;
          return reply;
        });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('Android 11 이하는 앱 채널로 읽는다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    reply = {'lat': 37.5, 'lng': 127.0};
    final r = await const DeviceLocation().read();
    expect(r, (lat: 37.5, lng: 127.0));
    expect(calls, ['legacy', 'read']);
    expect(geo.reads, 0);
  });

  test('Android 11 이하에서 둘 다 못 받으면(null) 읽지 못한 것이다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(await const DeviceLocation().read(), isNull);
    expect(geo.reads, 0);
  });

  test('Android 11 이하에서 채널이 실패해도 읽지 못한 것으로 끝난다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    reply = PlatformException(code: 'x');
    expect(await const DeviceLocation().read(), isNull);
    expect(geo.reads, 0);
  });

  test('Android 12 이상은 geolocator 그대로다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    legacy = false;
    expect(await const DeviceLocation().read(), (lat: 1.0, lng: 2.0));
    expect(calls, ['legacy']);
    expect(geo.reads, 1);
  });

  test('iOS 는 채널을 부르지 않고 geolocator 그대로다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await const DeviceLocation().read(), (lat: 1.0, lng: 2.0));
    expect(calls, isEmpty);
    expect(geo.reads, 1);
  });
}
