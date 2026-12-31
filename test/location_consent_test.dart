import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pickup/home/home_location.dart';
import 'package:pickup/home/location.dart';
import 'package:pickup/home/location_consent.dart';
import 'package:pickup/member/demo_member_api.dart';
import 'package:pickup/member/member_api.dart';
import 'package:pickup/member/member_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'fake_location.dart';

const _a = Member(email: 'a@whale.test', name: '김지영', phone: '01012345678');
const _b = Member(email: 'b@whale.test', name: '이민수', phone: '01087654321');

/// 서버에 저장된 동의를 직접 바꾸고, 약관 조회와 저장을 붙잡는다.
class _Api extends DemoMemberApi {
  bool agreed = true;
  DateTime? changedAt = DateTime(2026);
  bool fail = false;

  /// 저장은 되고 답만 끊긴다.
  bool loseAnswer = false;
  Completer<void>? holdTerms;
  Completer<void>? holdSave;

  /// 서버가 답을 정한 뒤 보내기 전에 붙잡는다.
  Completer<void>? holdConsent;

  @override
  Future<({bool agreed, DateTime? changedAt, String? version})>
  locationConsent() async {
    if (fail) throw MemberError.network;
    final agreed = this.agreed;
    await holdConsent?.future;
    return (
      agreed: agreed,
      changedAt: changedAt,
      version: agreed ? DemoMemberApi.termsVersion : null,
    );
  }

  @override
  Future<Terms> terms(TermsType type) async {
    await holdTerms?.future;
    return super.terms(type);
  }

  @override
  Future<DateTime> saveConsent(
    Consent consent,
    bool agreed, {
    String? termsVersion,
  }) async {
    await holdSave?.future;
    if (fail) throw MemberError.network;
    this.agreed = agreed;
    if (loseAnswer) throw MemberError.network;
    return DateTime.now();
  }
}

/// 회원의 확인자료를 지우지 못하는 기기.
class _NoMemberRecordsRemoval extends InMemorySharedPreferencesStore {
  _NoMemberRecordsRemoval() : super.empty();

  @override
  Future<bool> remove(String key) => key.contains('memberRecords')
      ? throw StateError('저장 실패')
      : super.remove(key);
}

/// 회원의 확인자료를 지우는 동안 [hold] 로 붙잡는 기기.
class _SlowMemberRecordsRemoval extends InMemorySharedPreferencesStore {
  _SlowMemberRecordsRemoval() : super.empty();

  Completer<void>? hold = Completer<void>();

  @override
  Future<bool> remove(String key) async {
    if (key.contains('memberRecords')) await hold?.future;
    return super.remove(key);
  }
}

/// 서울 중구에 주소를 정한 적이 있고, 비회원으로 위치에 동의한 기기.
const _device = {
  'location.agreed': true,
  'location.version': DemoMemberApi.termsVersion,
  'place.address': '서울 중구 무교로 16',
  'place.lat': 37.56,
  'place.lng': 126.97,
};

void main() {
  late _Api api;
  late MemberSession session;
  late FakeLocation device;

  Future<void> start({Member? member}) async {
    SharedPreferences.setMockInitialValues(_device);
    deviceLocation = device = FakeLocation(
      current: LocationPermission.whileInUse,
      position: (lat: 37.5665, lng: 126.978),
    );
    api = _Api();
    session = MemberSession(api, member);
    locationConsent = LocationConsent(session)
      ..addListener(homeLocation.onConsent);
    await homeLocation.relocate();
    expect(homeLocation.place!.isCurrent, isTrue);
  }

  test('저장된 주소가 있어도 동의한 회원이 로그인 · 로그아웃하면 현재 위치를 다시 쓴다', () async {
    await start();
    session.value = _a;
    await pumpEventQueue();
    expect(homeLocation.place!.isCurrent, isTrue);
    expect(locationConsent.value, isTrue);
    session.value = null;
    await pumpEventQueue();
    expect(homeLocation.place!.isCurrent, isTrue);
  });

  test('고객이 고른 주소는 로그인해도 바꾸지 않고 동의만 확인한다', () async {
    await start();
    const chosen = Place.address('서울 종로구 세종로 1', 37.57, 126.97);
    homeLocation.set((place: chosen, failed: false), chosen: true);
    session.value = _a;
    await pumpEventQueue();
    expect(homeLocation.place, chosen);
    expect(locationConsent.value, isTrue);
  });

  test('동의하지 않은 회원이 로그인하면 비회원의 현재 위치를 버린다', () async {
    await start();
    api.agreed = false;
    session.value = _a;
    await pumpEventQueue();
    expect(homeLocation.place!.address, '서울 중구 무교로 16');
  });

  test('다른 기기에서 철회했으면 이 기기의 확인자료도 파기한다', () async {
    await start(member: _a);
    expect(await LocationStore.records(member: _a.email), hasLength(1));
    api.agreed = false;
    await locationConsent.check();
    expect(locationConsent.value, isFalse);
    expect(await LocationStore.records(member: _a.email), isEmpty);
  });

  test('철회하기 전에 보낸 확인이 늦게 와도 동의로 되돌리지 않는다', () async {
    await start(member: _a);
    api.holdSave = Completer<void>();
    final withdrawal = locationConsent.withdraw();
    api.holdTerms = Completer<void>();
    final late = homeLocation.relocate();
    await pumpEventQueue();
    final reads = device.reads;
    api.holdSave!.complete();
    await withdrawal;
    api.holdTerms!.complete();
    await late;
    await pumpEventQueue();
    expect(locationConsent.value, isFalse);
    expect(device.reads, reads);
    expect(await LocationStore.records(member: _a.email), isEmpty);
  });

  test('동의를 저장하는 사이 로그아웃하면 비회원의 동의가 되지 않는다', () async {
    await start(member: _a);
    await LocationStore.withdraw();
    api.holdSave = Completer<void>();
    final agreement = locationConsent.agree(DemoMemberApi.termsVersion);
    session.value = null;
    await pumpEventQueue();
    api.holdSave!.complete();
    await agreement;
    expect(locationConsent.value, isNot(isTrue));
  });

  test('탈퇴하는 사이 읽던 위치는 확인자료를 다시 쓰지 않는다', () async {
    await start(member: _a);
    device.hold = Completer<void>();
    final reading = homeLocation.relocate();
    await pumpEventQueue();
    await locationConsent.purge();
    device.hold!.complete();
    await reading;
    await pumpEventQueue();
    final p = await SharedPreferences.getInstance();
    expect(p.getKeys(), isEmpty);
  });

  test('확인자료는 회원마다 따로 저장하고 자기 것만 파기한다', () async {
    await start(member: _a);
    session.value = _b;
    await pumpEventQueue();
    expect(await LocationStore.records(member: _b.email), hasLength(1));
    await locationConsent.withdraw();
    expect(await LocationStore.records(member: _b.email), isEmpty);
    expect(await LocationStore.records(member: _a.email), hasLength(1));
    final p = await SharedPreferences.getInstance();
    expect(p.getKeys().where((k) => k.contains('@')), isEmpty);
  });

  test('위치를 읽는 사이 회원이 바뀌면 새 회원이 동의했어도 버리고 기록하지 않는다', () async {
    await start(member: _a);
    final hold = device.hold = Completer<void>();
    final reading = homeLocation.relocate();
    await pumpEventQueue();
    device.hold = null;
    session.value = _b;
    await locationConsent.check();
    expect(locationConsent.value, isTrue);
    hold.complete();
    await reading;
    await pumpEventQueue();
    // B 의 것은 바뀐 뒤 새로 읽은 한 건뿐이다.
    expect(await LocationStore.records(member: _b.email), hasLength(1));
    expect(await LocationStore.records(member: _a.email), hasLength(1));
  });

  test('고른 주소를 쓰는 중에 돌아와도 다른 기기의 철회를 확인해 확인자료를 파기한다', () async {
    await start(member: _a);
    const chosen = Place.address('서울 종로구 세종로 1', 37.57, 126.97);
    homeLocation.set((place: chosen, failed: false), chosen: true);
    api.agreed = false;
    homeLocation.onResume();
    await pumpEventQueue();
    expect(await LocationStore.records(member: _a.email), isEmpty);
    expect(homeLocation.place, chosen);
  });

  test('쓰던 동의를 확인하지 못하면 현재 위치를 버린다', () async {
    await start(member: _a);
    api.fail = true;
    await locationConsent.check();
    await pumpEventQueue();
    expect(locationConsent.value, isNull);
    expect(homeLocation.place!.address, '서울 중구 무교로 16');
  });

  test('회원이 철회하면 이 기기의 비회원 동의 · 확인자료도 없어져 로그아웃해도 위치를 읽지 않는다', () async {
    await start();
    session.value = _a;
    await pumpEventQueue();
    expect(await LocationStore.records(), isNotEmpty);
    await locationConsent.withdraw();
    session.value = null;
    await pumpEventQueue();
    final reads = device.reads;
    homeLocation.onResume();
    await pumpEventQueue();
    expect(device.reads, reads);
    expect(locationConsent.value, isFalse);
    expect(await LocationStore.agreedVersion(), isNull);
    expect(await LocationStore.records(), isEmpty);
    expect(homeLocation.place!.address, '서울 중구 무교로 16');
  });

  test('비회원 동의가 없는 기기에서도 회원이 철회하면 공용 확인자료를 파기한다', () async {
    await start(member: _a);
    await LocationStore.withdraw();
    await LocationStore.record();
    await locationConsent.withdraw();
    expect(await LocationStore.records(), isEmpty);
  });

  test('다른 기기에서 철회한 것은 이 기기의 비회원 동의에 영향이 없다', () async {
    await start(member: _a);
    api.agreed = false;
    await locationConsent.check();
    expect(await LocationStore.agreedVersion(), DemoMemberApi.termsVersion);
  });

  for (final saved in [true, false]) {
    test(
      '앱을 열 때 동의 확인이 늦어도 ${saved ? '마지막 주소' : '기준 위치 없는'} 목록을 먼저 보인다',
      () async {
        await start(member: _a);
        if (!saved) {
          final p = await SharedPreferences.getInstance();
          await p.remove('place.address');
        }
        homeLocation = HomeLocation();
        locationConsent = LocationConsent(session)
          ..addListener(homeLocation.onConsent);
        final reads = device.reads;
        final hold = api.holdTerms = Completer<void>();
        final opening = homeLocation.relocate();
        await pumpEventQueue();
        expect(homeLocation.place?.address, saved ? '서울 중구 무교로 16' : null);
        expect(homeLocation.reading, !saved);
        expect(device.reads, reads);
        hold.complete();
        await opening;
        await pumpEventQueue();
        expect(homeLocation.place!.isCurrent, isTrue);
        expect(device.reads, reads + 1);
      },
    );
  }

  test('확인에 실패했다가 다시 확인되면 현재 위치로 돌아온다', () async {
    await start(member: _a);
    api.fail = true;
    homeLocation.onResume();
    await pumpEventQueue();
    expect(homeLocation.place!.isCurrent, isFalse);
    api.fail = false;
    homeLocation.onResume();
    await pumpEventQueue();
    expect(homeLocation.place!.isCurrent, isTrue);
  });

  test('다른 기기에서 동의했으면 돌아왔을 때 현재 위치를 쓰고, 고른 주소는 유지한다', () async {
    await start(member: _a);
    api.agreed = false;
    await locationConsent.check();
    await pumpEventQueue();
    expect(homeLocation.place!.isCurrent, isFalse);
    api.agreed = true;
    homeLocation.onResume();
    await pumpEventQueue();
    expect(homeLocation.place!.isCurrent, isTrue);

    const chosen = Place.address('서울 종로구 세종로 1', 37.57, 126.97);
    api.agreed = false;
    await locationConsent.check();
    await pumpEventQueue();
    homeLocation.set((place: chosen, failed: false), chosen: true);
    api.agreed = true;
    homeLocation.onResume();
    await pumpEventQueue();
    expect(homeLocation.place, chosen);
  });

  group('철회를 서버에 저장하지 못하면', () {
    Future<void> failToWithdraw() async {
      await start(member: _a);
      await LocationStore.setPaused(true);
      api.fail = true;
      await expectLater(
        locationConsent.withdraw(),
        throwsA(isA<MemberError>()),
      );
      api.fail = false;
    }

    /// 앱을 다시 켠다. 기기에 저장한 것만 이어진다.
    Future<void> restart() async {
      homeLocation = HomeLocation();
      locationConsent = LocationConsent(session)
        ..addListener(homeLocation.onConsent);
      await homeLocation.relocate();
      await pumpEventQueue();
    }

    test('앱을 다시 켜거나 다시 로그인해도 위치를 읽지 않고 일시 중지도 풀지 않는다', () async {
      await failToWithdraw();
      expect(await LocationStore.paused(), isTrue);
      await LocationStore.setPaused(false);
      final reads = device.reads;
      await restart();
      session.value = null;
      await pumpEventQueue();
      session.value = _a;
      await pumpEventQueue();
      expect(locationConsent.value, isFalse);
      expect(device.reads, reads);
    });

    test('저장은 되고 답만 끊겼으면 다음에 확인할 때 일시 중지를 푼다', () async {
      await start(member: _a);
      await LocationStore.clearRecords(_a.email);
      await LocationStore.setPaused(true);
      api.loseAnswer = true;
      await expectLater(
        locationConsent.withdraw(),
        throwsA(isA<MemberError>()),
      );
      expect(await LocationStore.paused(), isTrue);
      await locationConsent.check();
      expect(await LocationStore.paused(), isFalse);
      expect(await LocationStore.unsavedWithdrawal(_a.email), isFalse);
    });

    test('그 전에 보낸 동의의 답이 늦게 와도 철회 표시를 지우지 않는다', () async {
      await start(member: _a);
      final hold = api.holdSave = Completer<void>();
      final agreed = locationConsent.agree(DemoMemberApi.termsVersion);
      await pumpEventQueue();
      api
        ..holdSave = null
        ..fail = true;
      await expectLater(
        locationConsent.withdraw(),
        throwsA(isA<MemberError>()),
      );
      api.fail = false;
      hold.complete();
      await agreed;
      expect(await LocationStore.unsavedWithdrawal(_a.email), isTrue);
      await restart();
      expect(locationConsent.value, isFalse);
    });

    test('저장은 되고 답만 끊긴 뒤 다른 기기에서 다시 동의하면 위치를 읽는다', () async {
      await start(member: _a);
      api.loseAnswer = true;
      await expectLater(
        locationConsent.withdraw(),
        throwsA(isA<MemberError>()),
      );
      await locationConsent.check();
      api.agreed = true;
      await locationConsent.check();
      expect(locationConsent.value, isTrue);
    });

    test('다시 동의하는 사이 로그아웃해도 철회 표시를 지운다', () async {
      await failToWithdraw();
      final hold = api.holdSave = Completer<void>();
      final agreed = locationConsent.agree(DemoMemberApi.termsVersion);
      await pumpEventQueue();
      session.value = null;
      await pumpEventQueue();
      hold.complete();
      await agreed;
      expect(await LocationStore.unsavedWithdrawal(_a.email), isFalse);
    });

    test('그 전에 보낸 확인의 답이 늦게 와도 철회 표시를 지우지 않는다', () async {
      await start(member: _a);
      api.agreed = false;
      await locationConsent.check();
      final hold = api.holdConsent = Completer<void>();
      final checked = locationConsent.check();
      await pumpEventQueue();
      await locationConsent.agree(DemoMemberApi.termsVersion);
      api.fail = true;
      await expectLater(
        locationConsent.withdraw(),
        throwsA(isA<MemberError>()),
      );
      api.fail = false;
      hold.complete();
      await checked;
      expect(await LocationStore.unsavedWithdrawal(_a.email), isTrue);
    });

    test('먼저 보낸 철회의 답이 늦게 와도 나중 철회의 표시를 지우지 않는다', () async {
      await start(member: _a);
      final hold = api.holdSave = Completer<void>();
      final first = locationConsent.withdraw();
      await pumpEventQueue();
      api.holdSave = null;
      await locationConsent.agree(DemoMemberApi.termsVersion);
      api.fail = true;
      await expectLater(
        locationConsent.withdraw(),
        throwsA(isA<MemberError>()),
      );
      api.fail = false;
      hold.complete();
      await first;
      expect(await LocationStore.unsavedWithdrawal(_a.email), isTrue);
    });

    test('다시 동의하는 사이 다른 회원으로 바꿔 철회해도 앞 회원의 철회 표시를 지운다', () async {
      await failToWithdraw();
      final hold = api.holdSave = Completer<void>();
      final agreed = locationConsent.agree(DemoMemberApi.termsVersion);
      await pumpEventQueue();
      api.holdSave = null;
      session.value = _b;
      await pumpEventQueue();
      await locationConsent.withdraw();
      hold.complete();
      await agreed;
      expect(await LocationStore.unsavedWithdrawal(_a.email), isFalse);
    });

    test('확인자료를 파기하는 사이 다시 동의하고 철회해도 철회 표시를 지우지 않는다', () async {
      for (final first in [
        () => locationConsent.withdraw(),
        () {
          api.agreed = false;
          return locationConsent.check();
        },
      ]) {
        await start(member: _a);
        final store = _SlowMemberRecordsRemoval();
        SharedPreferencesStorePlatform.instance = store;
        final done = first();
        await pumpEventQueue();
        await locationConsent.agree(DemoMemberApi.termsVersion);
        api.fail = true;
        await expectLater(
          locationConsent.withdraw(),
          throwsA(isA<MemberError>()),
        );
        api.fail = false;
        store.hold!.complete();
        await done;
        expect(await LocationStore.unsavedWithdrawal(_a.email), isTrue);
      }
    });

    test('다른 회원에게는 영향이 없다', () async {
      await failToWithdraw();
      await LocationStore.setPaused(false);
      session.value = _b;
      await pumpEventQueue();
      expect(homeLocation.place!.isCurrent, isTrue);
    });

    test('다시 철회해 저장하면 일시 중지를 풀고, 다시 동의하면 위치를 읽는다', () async {
      await failToWithdraw();
      await locationConsent.withdraw();
      expect(await LocationStore.paused(), isFalse);
      expect(await LocationStore.unsavedWithdrawal(_a.email), isFalse);

      await failToWithdraw();
      await LocationStore.setPaused(false);
      await locationConsent.agree(DemoMemberApi.termsVersion);
      await restart();
      expect(homeLocation.place!.isCurrent, isTrue);
    });
  });

  test('동의 확인이 늦는 사이 철회했다가 다시 동의해도 현재 위치로 돌아온다', () async {
    await start(member: _a);
    final hold = api.holdTerms = Completer<void>();
    homeLocation.onResume();
    await pumpEventQueue();
    await locationConsent.withdraw();
    await pumpEventQueue();
    api.holdTerms = null;
    await locationConsent.agree(DemoMemberApi.termsVersion);
    await pumpEventQueue();
    hold.complete();
    await pumpEventQueue();
    expect(homeLocation.place!.isCurrent, isTrue);
  });

  test('기기에 저장하지 못해도 철회를 서버에 저장한다', () async {
    await start(member: _a);
    // 동의 내력의 형식이 달라 비회원 동의의 철회가 예외로 끝난다.
    await (await SharedPreferences.getInstance()).setString(
      'location.history',
      '',
    );
    final errors = <FlutterErrorDetails>[];
    final onError = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = onError);
    await locationConsent.withdraw();
    expect(api.agreed, isFalse);
    expect(errors, hasLength(1));
    expect(locationConsent.value, isFalse);
    expect(await LocationStore.records(member: _a.email), isEmpty);
  });

  test('철회를 저장한 뒤 확인자료를 파기하지 못하면 다음에 확인할 때 다시 파기한다', () async {
    await start(member: _a);
    await LocationStore.setPaused(true);
    SharedPreferencesStorePlatform.instance = _NoMemberRecordsRemoval();
    final onError = FlutterError.onError;
    FlutterError.onError = (_) {};
    addTearDown(() => FlutterError.onError = onError);
    await locationConsent.withdraw();
    expect(api.agreed, isFalse);
    expect(await LocationStore.paused(), isTrue);
    SharedPreferencesStorePlatform.instance =
        InMemorySharedPreferencesStore.empty();
    await locationConsent.check();
    expect(await LocationStore.paused(), isFalse);
  });
}
