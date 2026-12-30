import 'dart:async';
import 'dart:convert';
import 'dart:io' show HandshakeException;

import 'package:http/http.dart' as http;

/// 서버 주소. `--dart-define=PICKUP_API_URL=https://…` 로 준다.
const apiUrl = String.fromEnvironment('PICKUP_API_URL');

/// 로그인한 회원의 액세스 토큰, 비회원이면 null. [expired] 는 서버가 거절한 토큰이라 갱신해서 준다.
typedef AccessToken = Future<String?> Function({String? expired});

/// 앱이 쓰는 서버 호출부. 앱을 시작할 때 한 번 만든다.
late ApiClient api;

/// 서버가 거절했거나 닿지 않았다. [status] 0 은 연결 실패 · 시간 초과다.
class ApiException implements Exception {
  const ApiException(this.status, this.message, {this.code, this.body});

  final int status;
  final String message;

  /// 서버가 붙인 오류 코드(`CART_OTHER_STORE` 등). 입력 검증 오류 · 연결 실패는 null 이다.
  final String? code;

  /// 오류 응답 본문. 코드 말고 함께 온 값(`cartStoreId` 등)을 읽을 때 쓴다.
  final Map<String, dynamic>? body;

  @override
  String toString() => 'ApiException($status, $message)';
}

/// whale-erp-api `/pickup/*` 를 부른다. 화면은 이 객체로만 서버를 부른다.
class ApiClient {
  ApiClient(this.baseUrl, {http.Client? client, this.accessToken})
    : _client = client ?? http.Client();

  static const timeout = Duration(seconds: 15);
  static const offlineMessage = '서버에 연결할 수 없습니다.';
  static const failMessage = '요청을 처리하지 못했습니다.';

  final String baseUrl;

  /// 로그인했으면 모든 요청에 토큰을 싣는다 — 공개 경로는 읽지 않고, 점포 메인은 내 찜 여부를 본다.
  final AccessToken? accessToken;
  final http.Client _client;

  Future<Object?> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Object?> put(String path, [Object? body]) =>
      _send('PUT', path, json: body);

  Future<Object?> patch(String path, Object body) =>
      _send('PATCH', path, json: body);

  /// [show503] 면 서버가 503 에 실어 보낸 문구를 그대로 보인다(주소 검색처럼 서버가 일부러 보내는 문구만).
  Future<Object?> post(String path, Object body, {bool show503 = false}) =>
      _send('POST', path, json: body, show503: show503);

  Future<Object?> delete(String path) => _send('DELETE', path);

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? json,
    bool show503 = false,
  }) async {
    Future<http.Response> send(String? token) {
      final request =
          http.Request(
              method,
              Uri.parse('$baseUrl$path').replace(queryParameters: query),
            )
            ..headers['accept'] = 'application/json'
            ..headers.addAll({
              if (token != null) 'authorization': 'Bearer $token',
            });
      if (json != null) {
        request
          ..headers['content-type'] = 'application/json'
          ..body = jsonEncode(json);
      }
      // 응답 머리와 본문을 합쳐 한 번만 잰다.
      return _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    }

    http.Response res;
    try {
      final token = await _token();
      res = await send(token);
      // 액세스 토큰이 만료됐으면 한 번 갱신해 다시 부른다. 갱신하지 못하면(접속 종료) 회원 쪽이 로그아웃시킨다.
      if (res.statusCode == 401 && token != null) {
        final renewed = await _token(expired: token);
        if (renewed != null && renewed != token) res = await send(renewed);
      }
    } on TimeoutException {
      throw const ApiException(0, offlineMessage);
    } on http.ClientException {
      throw const ApiException(0, offlineMessage);
    } on HandshakeException {
      throw const ApiException(0, offlineMessage);
    }
    // charset 이 없는 응답도 한글이 깨지지 않게 UTF-8 로 읽는다.
    final text = utf8.decode(res.bodyBytes, allowMalformed: true);
    final body = text.isEmpty ? null : _json(text);
    final ok = res.statusCode >= 200 && res.statusCode < 300;
    // 공용 와이파이 로그인 화면처럼 200 으로 HTML 이 오면 빈 결과가 아니라 실패다.
    if (ok && (text.isEmpty || body != null)) return body;
    if (ok) throw ApiException(res.statusCode, failMessage);
    // Nest 오류 응답은 { message } 이고, 입력 검증 오류는 문구 목록이다.
    final raw = body is Map ? body['message'] : null;
    final first = raw is List && raw.isNotEmpty ? raw.first : raw;
    // 5xx 문구(Internal server error 등)는 고객에게 보이지 않는다.
    final shown = res.statusCode < 500 || (show503 && res.statusCode == 503);
    final message = first is String && shown ? first : failMessage;
    final code = body is Map ? body['code'] : null;
    throw ApiException(
      res.statusCode,
      message,
      code: code is String ? code : null,
      body: body is Map<String, dynamic> ? body : null,
    );
  }

  /// 토큰을 갱신하다 서버에 닿지 않으면 연결 실패로 본다.
  Future<String?> _token({String? expired}) async {
    try {
      return await accessToken?.call(expired: expired);
    } on Exception {
      throw const ApiException(0, offlineMessage);
    }
  }

  static Object? _json(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
