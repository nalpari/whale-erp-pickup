import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pickup/member/http_member_api.dart';
import 'package:pickup/member/member_api.dart';
import 'package:pickup/member/token_store.dart';

const _customer = {
  'customerId': 1,
  'customerCode': 'C00000001',
  'email': 'kim@whale.test',
  'name': '김지영',
  'phone': '01012345678',
};
const _login = {
  'accessToken': 'a1',
  'refreshToken': 'r1',
  'refreshTokenExpiresAt': '2099-01-23T00:00:00.000Z',
  'customer': _customer,
};

/// 서버 대신 답한다. 받은 요청을 순서대로 [calls] 에 적는다.
class FakeServer {
  final calls = <String>[];
  final bodies = <String, Object?>{};

  /// 답을 미루는 경로.
  final slow = <String, Future<http.Response>>{};
  final replies = <String, http.Response Function(http.Request)>{
    'POST auth/login': (_) => json(200, _login),
    'POST auth/refresh': (_) => json(200, {
      'accessToken': 'a2',
      'refreshTokenExpiresAt': '2099-01-23T00:00:00.000Z',
    }),
    'GET auth/me': (_) => json(200, _customer),
    'POST auth/logout': (_) => http.Response('', 204),
  };

  static http.Response json(int status, Object body) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  late final client = MockClient((request) async {
    final key =
        '${request.method} ${request.url.path.replaceFirst('/pickup/', '')}';
    calls.add(key);
    if (request.body.isNotEmpty) bodies[key] = jsonDecode(request.body);
    return slow[key] ?? replies[key]!(request);
  });
}

/// 삭제가 [gate] 를 기다린다.
class _SlowDelete extends FakeTokenStore {
  Completer<void>? gate;
  bool waiting = false;

  @override
  Future<void> write(String key, String? value) async {
    if (value == null && gate != null) {
      waiting = true;
      await gate!.future;
      return;
    }
    await super.write(key, value);
  }
}

void main() {
  late FakeServer server;
  late FakeTokenStore store;
  late HttpMemberApi api;
  late int signedOut;

  HttpMemberApi open() =>
      HttpMemberApi('http://api.test', store, client: server.client)
        ..onSignedOut = () => signedOut++;

  setUp(() {
    server = FakeServer();
    store = FakeTokenStore();
    signedOut = 0;
    api = open();
  });

  Future<Member> login() =>
      api.login('kim@whale.test', 'whale123!', keep: true);
  Matcher fails(MemberError e) => throwsA(e);

  test('로그인하면 앱을 다시 켜도 유지되고, 로그아웃하면 끝난다', () async {
    await login();
    expect((await open().restore())?.name, '김지영');
    await api.logout();
    expect(await open().restore(), isNull);
  });

  test('다시 켤 때 서버에 닿지 못하면 마지막 회원으로 열고, 접속이 끝났으면 로그아웃한다', () async {
    await login();
    server.replies['POST auth/refresh'] = (_) =>
        throw http.ClientException('offline');
    expect((await open().restore())?.email, 'kim@whale.test');
    server.replies['POST auth/refresh'] = (_) =>
        FakeServer.json(401, {'statusCode': 401, 'message': '만료'});
    expect(await open().restore(), isNull);
    expect(signedOut, 1);
    server.calls.clear();
    expect(await open().restore(), isNull);
    expect(server.calls, isEmpty);
  });

  test('액세스 토큰이 만료되면 한 번만 갱신하고 다시 부른다', () async {
    await login();
    server.replies['GET me/consents'] = (r) =>
        r.headers['authorization'] == 'Bearer a2'
        ? FakeServer.json(200, {
            'marketingPush': true,
            'marketingSms': false,
            'location': false,
          })
        : FakeServer.json(401, {'statusCode': 401, 'message': '만료'});
    final results = await Future.wait([api.consents(), api.consents()]);
    expect(results.first[Consent.marketingPush], isTrue);
    expect(server.calls.where((c) => c == 'POST auth/refresh'), hasLength(1));
    expect(signedOut, 0);
  });

  test('위치 동의의 일시와 약관 버전을 읽고, 없으면 null 이다', () async {
    await login();
    server.replies['GET me/consents'] = (_) => FakeServer.json(200, {
      'marketingPush': false,
      'marketingSms': false,
      'location': true,
      'locationChangedAt': '2026-12-24T01:00:00.000Z',
      'locationTermsVersion': 'v0.1',
    });
    expect(await api.locationConsent(), (
      agreed: true,
      changedAt: DateTime.utc(2026, 12, 24, 1),
      version: 'v0.1',
    ));
    server.replies['GET me/consents'] = (_) => FakeServer.json(200, {
      'marketingPush': false,
      'marketingSms': false,
      'location': false,
      'locationChangedAt': null,
      'locationTermsVersion': null,
    });
    expect(await api.locationConsent(), (
      agreed: false,
      changedAt: null,
      version: null,
    ));
  });

  test(
    '다른 서버 호출에 실을 토큰 — 비회원은 null, 거절된 토큰은 한 번만 갱신, 접속이 끝났으면 로그아웃하고 null',
    () async {
      expect(await api.accessToken(), isNull);
      expect(server.calls, isEmpty);
      await login();
      expect(await api.accessToken(), 'a1');
      final renewed = await Future.wait([
        api.accessToken(expired: 'a1'),
        api.accessToken(expired: 'a1'),
      ]);
      expect(renewed, ['a2', 'a2']);
      expect(server.calls.where((c) => c == 'POST auth/refresh'), hasLength(1));
      // 다른 요청이 이미 갱신했으면 다시 갱신하지 않는다.
      expect(await api.accessToken(expired: 'a1'), 'a2');
      expect(server.calls.where((c) => c == 'POST auth/refresh'), hasLength(1));
      server.replies['POST auth/refresh'] = (_) =>
          FakeServer.json(401, {'statusCode': 401, 'message': '만료'});
      expect(await api.accessToken(expired: 'a2'), isNull);
      expect(signedOut, 1);
      expect(await api.accessToken(), isNull);
    },
  );

  test('그사이 로그아웃하고 다시 로그인했으면 앞 회원의 거절된 토큰으로 새 회원 토큰을 주지 않는다', () async {
    await login();
    final before = await api.accessToken();
    await api.logout();
    server.replies['POST auth/login'] = (_) =>
        FakeServer.json(200, {..._login, 'accessToken': 'b1'});
    await login();
    expect(await api.accessToken(), 'b1');
    expect(await api.accessToken(expired: before), isNull);
    expect(server.calls.where((c) => c == 'POST auth/refresh'), isEmpty);
    expect(await api.accessToken(), 'b1');
  });

  test('서버의 거절을 앱 오류로 바꾼다', () async {
    void reply(int status, Object body) =>
        server.replies['POST auth/login'] = (_) =>
            FakeServer.json(status, body);
    reply(401, {'code': 'LOGIN_FAILED'});
    await expectLater(login(), fails(MemberError.loginFailed));
    reply(429, {'code': 'LOGIN_LOCKED'});
    await expectLater(login(), fails(MemberError.loginLocked));
    reply(429, {'message': 'Too Many Requests'});
    await expectLater(login(), fails(MemberError.tooManyRequests));
    server.replies['POST auth/login'] = (_) =>
        http.Response('<html>Bad Gateway</html>', 502);
    await expectLater(login(), fails(MemberError.server));
    server.replies['POST auth/login'] = (_) =>
        throw http.ClientException('offline');
    await expectLater(login(), fails(MemberError.network));
    expect(signedOut, 0);
  });

  test('동의할 때 화면에 보인 약관 버전을 보내고, 바뀌었으면 다음에 새로 받는다', () async {
    await login();
    var version = 'v1';
    server.replies['GET terms/PICKUP_LOCATION'] = (_) =>
        FakeServer.json(200, {'title': '', 'version': version, 'content': ''});
    server.replies['PATCH me/consents'] = (r) =>
        (jsonDecode(r.body) as Map)['termsVersion'] == version
        ? FakeServer.json(200, {'changedAt': '2026-12-24T01:00:00.000Z'})
        : FakeServer.json(409, {'code': 'TERMS_CHANGED'});
    final old = await api.terms(TermsType.location);
    version = 'v2';
    await expectLater(
      api.saveConsent(Consent.location, true, termsVersion: old.version),
      fails(MemberError.termsChanged),
    );
    final now = await api.terms(TermsType.location);
    final at = await api.saveConsent(
      Consent.location,
      true,
      termsVersion: now.version,
    );
    expect(at.toUtc(), DateTime.utc(2026, 12, 24, 1));
  });

  test('앞 회원의 늦은 답이 새 로그인에 영향을 주지 않는다', () async {
    await login();
    final late = Completer<http.Response>();
    server.slow['PATCH me/consents'] = late.future;
    final old = api.saveConsent(Consent.marketingPush, false);
    final result = expectLater(old, fails(MemberError.signedOut));
    await pumpEventQueue();
    await api.logout();
    await login();
    late.complete(FakeServer.json(401, {'message': '만료'}));
    await result;
    expect(server.calls.where((c) => c == 'PATCH me/consents'), hasLength(1));
    expect(signedOut, 0);
    expect((await open().restore())?.name, '김지영');
  });

  test('서버가 답하지 않으면 켤 때는 5초, 다른 요청은 15초 뒤에 끝난다', () async {
    await login();
    final never = Completer<http.Response>().future;
    fakeAsync((async) {
      server.slow['POST auth/refresh'] = never;
      server.slow['POST auth/login'] = never;
      Member? restored;
      Object? error;
      open().restore().then((m) => restored = m);
      login().then(
        (_) {},
        onError: (Object e) {
          error = e;
        },
      );
      async.elapse(const Duration(seconds: 6));
      expect(restored?.name, '김지영');
      expect(error, isNull);
      async.elapse(const Duration(seconds: 10));
      expect(error, MemberError.network);
    });
  });

  test('접속 기간이 지났으면 서버에 닿지 못해도 회원 정보를 보이지 않는다', () async {
    server.replies['POST auth/login'] = (_) => FakeServer.json(200, {
      ..._login,
      'refreshTokenExpiresAt': '2020-01-01T00:00:00.000Z',
    });
    await login();
    server.replies['POST auth/refresh'] = (_) =>
        throw http.ClientException('offline');
    expect(await open().restore(), isNull);
  });

  test('약속한 모양이 아닌 답은 오류다', () async {
    await login();
    server.replies['GET auth/me'] = (_) => FakeServer.json(200, {});
    expect((await open().restore())?.name, '김지영');
    server.replies['POST auth/login'] = (_) => FakeServer.json(200, {});
    await expectLater(login(), fails(MemberError.server));
    server.replies['POST auth/login'] = (_) =>
        http.Response('<html></html>', 200);
    await expectLater(login(), fails(MemberError.server));
  });

  test('서버에 닿지 못해도 이 기기는 로그아웃하고, 기기 값은 유지한다', () async {
    await login();
    final device =
        (server.bodies['POST auth/login']! as Map)['deviceIdentifier'];
    server.replies['POST auth/logout'] = (_) =>
        throw http.ClientException('offline');
    await api.logout();
    expect(await open().restore(), isNull);
    await login();
    expect(
      (server.bodies['POST auth/login']! as Map)['deviceIdentifier'],
      device,
    );
  });

  test('저장에 실패해도 다음 요청은 지금 로그인한 회원의 토큰으로 갱신한다', () async {
    await login();
    store.failWrites = true;
    server.replies['POST auth/login'] = (_) =>
        FakeServer.json(200, {..._login, 'refreshToken': 'r2'});
    await login();
    server.replies['GET me/consents'] = (r) =>
        r.headers['authorization'] == 'Bearer a2'
        ? FakeServer.json(200, {for (final c in Consent.values) c.name: false})
        : FakeServer.json(401, {'message': '만료'});
    await api.consents();
    expect((server.bodies['POST auth/refresh']! as Map)['refreshToken'], 'r2');
  });

  test('앞 회원의 늦은 탈퇴 성공이 새 로그인을 지우지 않는다', () async {
    await login();
    final late = Completer<http.Response>();
    server.slow['POST me/withdrawal'] = late.future;
    final result = expectLater(
      api.withdraw(reasons: {WithdrawReason.values.first}, comment: ''),
      fails(MemberError.signedOut),
    );
    await pumpEventQueue();
    await api.logout();
    await login();
    late.complete(http.Response('', 204));
    await result;
    expect((await open().restore())?.name, '김지영');
  });

  test('마지막 회원으로 연 뒤에 서버가 접속이 끝났다고 답하면 로그아웃한다', () async {
    await login();
    fakeAsync((async) {
      final late = Completer<http.Response>();
      server.slow['POST auth/refresh'] = late.future;
      Member? restored;
      open().restore().then((m) => restored = m);
      async.elapse(const Duration(seconds: 6));
      expect(restored?.name, '김지영');
      late.complete(FakeServer.json(401, {'message': '만료'}));
      async.flushMicrotasks();
      expect(signedOut, 1);
    });
  });

  test('앞 회원의 만료를 처리하는 사이에 다시 로그인하면 새 회원에게 만료를 알리지 않는다', () async {
    final slow = _SlowDelete();
    store = slow;
    api = open();
    await login();
    server.replies['GET auth/me'] = (_) =>
        FakeServer.json(401, {'message': ''});
    server.replies['POST auth/refresh'] = (_) =>
        FakeServer.json(401, {'message': '만료'});
    slow.gate = Completer<void>();
    final restored = api.restore();
    await pumpEventQueue();
    expect(slow.waiting, isTrue);
    await login();
    slow.gate!.complete();
    await restored;
    expect(signedOut, 0);
  });

  test('저장소가 답하지 않아도 첫 화면은 연다', () {
    fakeAsync((async) {
      store.stuck = true;
      var isOpen = false;
      open().restore().then((m) => isOpen = m == null);
      async.elapse(const Duration(seconds: 9));
      expect(isOpen, isTrue);
    });
  });

  test('저장소를 읽지 못해도 로그인할 수 있다', () async {
    store.failReads = true;
    expect((await login()).name, '김지영');
    expect(
      (server.bodies['POST auth/login']! as Map)['deviceIdentifier'],
      isNull,
    );
  });
}

class FakeTokenStore extends MemoryTokenStore {
  bool failWrites = false;
  bool failReads = false;
  bool stuck = false;

  @override
  Future<String?> read(String key) async {
    if (stuck) await Completer<void>().future;
    if (failReads) throw MemberError.server;
    return super.read(key);
  }

  @override
  Future<void> write(String key, String? value) async {
    if (!failWrites) await super.write(key, value);
  }
}
