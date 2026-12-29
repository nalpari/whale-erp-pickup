import 'dart:async';
import 'dart:convert';
import 'dart:io' show HandshakeException;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// 서버 주소. `--dart-define=PICKUP_API_URL=https://…` 로 준다.
const apiUrl = String.fromEnvironment('PICKUP_API_URL');

/// 고객 인증이 생기기 전까지 쓰는 가상 고객 번호. `--dart-define=PICKUP_DEV_CUSTOMER=<번호>`.
/// 출시용 빌드에서는 넣지 않고, 서버도 개발 환경에서만 받는다.
const int? devCustomerId = kReleaseMode
    ? null
    : bool.hasEnvironment('PICKUP_DEV_CUSTOMER')
    ? int.fromEnvironment('PICKUP_DEV_CUSTOMER')
    : null;

/// 앱이 쓰는 서버 호출부. 앱을 시작할 때 한 번 만든다.
late ApiClient api;

/// 서버가 거절했거나 닿지 않았다. [status] 0 은 연결 실패 · 시간 초과다.
class ApiException implements Exception {
  const ApiException(this.status, this.message);

  final int status;
  final String message;

  @override
  String toString() => 'ApiException($status, $message)';
}

/// whale-erp-api `/pickup/*` 를 부른다. 화면은 이 객체로만 서버를 부른다.
class ApiClient {
  ApiClient(
    this.baseUrl, {
    http.Client? client,
    this.customerId = devCustomerId,
  }) : _client = client ?? http.Client();

  static const timeout = Duration(seconds: 15);
  static const offlineMessage = '서버에 연결할 수 없습니다.';
  static const failMessage = '요청을 처리하지 못했습니다.';

  final String baseUrl;
  final int? customerId;
  final http.Client _client;

  Future<Object?> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Object?> put(String path) => _send('PUT', path);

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
    final request =
        http.Request(
            method,
            Uri.parse('$baseUrl$path').replace(queryParameters: query),
          )
          ..headers['accept'] = 'application/json'
          ..headers.addAll({
            if (customerId != null) 'x-pickup-dev-customer': '$customerId',
          });
    if (json != null) {
      request
        ..headers['content-type'] = 'application/json'
        ..body = jsonEncode(json);
    }
    final http.Response res;
    try {
      // 응답 머리와 본문을 합쳐 한 번만 잰다.
      res = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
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
    throw ApiException(res.statusCode, message);
  }

  static Object? _json(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
