import 'package:geolocator/geolocator.dart';
import 'package:pickup/home/location.dart';

/// 시험용 기기 위치. 값을 바꿔 권한 · 위치 서비스 · 읽기 결과를 정한다.
class FakeLocation extends DeviceLocation {
  FakeLocation({
    this.current = LocationPermission.denied,
    this.afterRequest = LocationPermission.whileInUse,
    this.service = true,
    this.position,
  });

  LocationPermission current;
  LocationPermission afterRequest;
  bool service;
  ({double lat, double lng})? position;
  bool approx = false;
  int requests = 0;
  int reads = 0;
  int settingsOpened = 0;

  @override
  Future<bool> serviceOn() async => service;
  @override
  Future<LocationPermission> permission() async => current;
  @override
  Future<LocationPermission> request() async {
    requests++;
    return current = afterRequest;
  }

  @override
  Future<bool> openAppSettings() async {
    settingsOpened++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    settingsOpened++;
    return true;
  }

  @override
  Future<bool> approximate() async => approx;

  @override
  Future<({double lat, double lng})?> read() async {
    reads++;
    return position;
  }
}
