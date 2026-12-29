import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pickup/api/api_client.dart';

ApiClient _client(
  Future<http.Response> Function(http.Request) handler, {
  AccessToken? token,
}) => ApiClient(
  'https://api.test',
  client: MockClient(handler),
  accessToken: token,
);

void main() {
  test('주소 · 검색어 · 로그인 토큰을 붙여 JSON 을 받는다', () async {
    late http.Request sent;
    final body = await _client(
      (r) async {
        sent = r;
        // charset 없이 와도 한글을 UTF-8 로 읽는다.
        return http.Response.bytes(
          utf8.encode(jsonEncode({'total': 1, 'name': '라떼'})),
          200,
          headers: {'content-type': 'application/json'},
        );
      },
      token: ({expired}) async => 'tok',
    ).get('/pickup/stores/search', query: {'q': '라떼'});
    expect(body, {'total': 1, 'name': '라떼'});
    expect(
      sent.url.toString(),
      'https://api.test/pickup/stores/search?q=%EB%9D%BC%EB%96%BC',
    );
    expect(sent.headers['authorization'], 'Bearer tok');
  });

  test('비회원이면 토큰을 붙이지 않는다', () async {
    late http.Request sent;
    await _client((r) async {
      sent = r;
      return http.Response('', 204);
    }).put('/pickup/me/favorites/1');
    expect(sent.headers.containsKey('authorization'), isFalse);
  });

  test('토큰이 거절되면(401) 한 번 갱신해 다시 부르고, 갱신하지 못하면 401 을 그대로 준다', () async {
    final sent = <String?>[];
    final asked = <String?>[];
    Future<http.Response> handler(http.Request r) async {
      sent.add(r.headers['authorization']);
      return r.headers['authorization'] == 'Bearer new'
          ? http.Response('{}', 200)
          : http.Response('{"message":"expired"}', 401);
    }

    await _client(
      handler,
      token: ({expired}) async {
        asked.add(expired);
        return expired == null ? 'old' : 'new';
      },
    ).get('/pickup/stores/1');
    expect(sent, ['Bearer old', 'Bearer new']);
    expect(asked, [null, 'old']);

    sent.clear();
    final error =
        await _client(
              handler,
              token: ({expired}) async => expired == null ? 'old' : null,
            )
            .get('/pickup/me/favorites')
            .then<Object>((_) => 'ok', onError: (Object e) => e);
    expect(sent, ['Bearer old']);
    expect((error as ApiException).status, 401);
  });

  test('토큰을 갱신하다 서버에 닿지 않으면 연결 실패다', () async {
    final error = await _client(
      (_) async => http.Response('{}', 200),
      token: ({expired}) async => throw const SocketLike(),
    ).get('/x').then<Object>((_) => 'ok', onError: (Object e) => e);
    expect((error as ApiException).message, ApiClient.offlineMessage);
  });

  test('서버 거절은 문구와 함께, 검증 오류 목록은 첫 문구로 바꾼다', () async {
    Future<Object> fail(Object body) => _client(
      (_) async => http.Response.bytes(utf8.encode(jsonEncode(body)), 400),
    ).get('/x').then<Object>((_) => 'ok', onError: (Object e) => e);
    final one = await fail({'message': '검색어는 50자까지입니다.'}) as ApiException;
    expect((one.status, one.message), (400, '검색어는 50자까지입니다.'));
    final list = await fail({
      'message': ['검색어에 쓸 수 없는 문자가 있습니다.'],
    }) as ApiException;
    expect(list.message, '검색어에 쓸 수 없는 문자가 있습니다.');
    final html =
        await _client((_) async => http.Response('<html>login</html>', 200))
                .get('/x')
                .then<Object>((_) => 'ok', onError: (Object e) => e)
            as ApiException;
    expect((html.status, html.message), (200, ApiClient.failMessage));
    final crash =
        await _client(
              (_) async => http.Response(
                jsonEncode({'message': 'Internal server error'}),
                500,
              ),
            ).get('/x').then<Object>((_) => 'ok', onError: (Object e) => e)
            as ApiException;
    expect((crash.status, crash.message), (500, ApiClient.failMessage));
    Future<ApiException> busy({required bool show503}) =>
        _client(
              (_) async => http.Response.bytes(
                utf8.encode(jsonEncode({'message': '지금은 주소를 검색할 수 없습니다.'})),
                503,
              ),
            )
            .post('/x', const {}, show503: show503)
            .then<Object>((_) => 'ok', onError: (Object e) => e)
            .then((e) => e as ApiException);
    expect((await busy(show503: true)).message, '지금은 주소를 검색할 수 없습니다.');
    expect((await busy(show503: false)).message, ApiClient.failMessage);
    final other = await fail({'statusCode': 400}) as ApiException;
    expect(other.message, '요청을 처리하지 못했습니다.');
  });

  test('연결 실패 · 시간 초과는 상태 0 이다', () async {
    final offline = _client((_) async => throw http.ClientException('down'));
    await expectLater(
      offline.get('/x'),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 0)),
    );
    final slow = _client((_) => Completer<http.Response>().future);
    await expectLater(
      slow.get('/x').timeout(ApiClient.timeout * 3),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 0)),
    );
  }, timeout: const Timeout(Duration(minutes: 1)));
}

class SocketLike implements Exception {
  const SocketLike();
}
