import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'member_api.dart';
import 'token_store.dart';

/// whale-erp-api `/pickup/*` 의 회원 경로를 부른다.
class HttpMemberApi implements MemberApi {
  HttpMemberApi(this._base, this._store, {http.Client? client})
    : _client = client ?? http.Client();

  static const _timeout = Duration(seconds: 15);

  /// 앱을 켤 때 첫 화면이 기다리는 시간.
  static const _restoreTimeout = Duration(seconds: 5);

  /// 갱신 토큰 · 만료 시각 · 회원을 한 번에 저장한다. 따로 저장하면 하나만 실패했을 때 앞 회원의 토큰과 섞인다.
  static const _sessionKey = 'pickup.session';
  static const _deviceKey = 'pickup.device';

  /// 서버 거절 값(`code`)과 앱 오류. 서버의 customer-rules.ts 와 같아야 한다.
  static const _errors = {
    'LOGIN_FAILED': MemberError.loginFailed,
    'LOGIN_LOCKED': MemberError.loginLocked,
    'EMAIL_TAKEN': MemberError.emailTaken,
    'TERMS_CHANGED': MemberError.termsChanged,
    'MEMBER_NOT_FOUND': MemberError.memberNotFound,
    'FIND_LOCKED': MemberError.findLocked,
    'CODE_MISMATCH': MemberError.codeMismatch,
    'CODE_EXPIRED': MemberError.codeExpired,
    'CODE_LOCKED': MemberError.codeLocked,
    'CODE_TOO_SOON': MemberError.codeTooSoon,
    'CODE_DAILY_LIMIT': MemberError.codeDailyLimit,
    'PASSWORD_MISMATCH': MemberError.passwordMismatch,
    'ORDER_IN_PROGRESS': MemberError.orderInProgress,
  };

  static const _termsCodes = {
    TermsType.service: 'PICKUP_SERVICE',
    TermsType.privacyConsent: 'PICKUP_PRIVACY',
    TermsType.thirdParty: 'PICKUP_THIRD_PARTY',
    TermsType.privacyPolicy: 'PICKUP_POLICY',
    TermsType.location: 'PICKUP_LOCATION',
    TermsType.finance: 'PICKUP_FINANCE',
    TermsType.marketing: 'PICKUP_MARKETING',
  };

  final String _base;
  final TokenStore _store;
  final http.Client _client;

  /// 서버가 접속을 끝냈을 때(만료 · 다른 기기에서 비밀번호 변경 · 탈퇴) 부른다.
  @override
  void Function()? onSignedOut;

  String? _access;

  /// 지금 로그인에서 마지막 갱신으로 바뀌기 전 토큰. 다른 요청이 이미 갱신했는지 가린다.
  String? _replaced;
  Future<void>? _refreshing;

  /// 로그인하거나 로그아웃할 때마다 바뀐다. 앞 로그인의 늦은 답을 가려낸다.
  int _login = 0;
  int _refreshingLogin = 0;

  /// 저장소나 서버가 답하지 않아도 첫 화면은 연다.
  @override
  Future<Member?> restore() => _restore(_login).timeout(
    _restoreTimeout + const Duration(seconds: 3),
    onTimeout: () {
      _login++;
      return null;
    },
  );

  Future<Member?> _restore(int login) async {
    try {
      if (await _saved() == null || login != _login) return null;
      final member = _member(
        await _signedIn(
          'GET',
          'auth/me',
        ).timeout(_restoreTimeout, onTimeout: () => throw MemberError.network),
      );
      if (login != _login) return null;
      await _save({'member': _memberJson(member)});
      return member;
    } on MemberError catch (e) {
      if (e == MemberError.signedOut) return null;
    }
    // 서버에 닿지 못한 것은 로그아웃이 아니다. 접속 기간 안이면 마지막으로 받은 회원으로 연다. 늦게라도 서버가 접속이
    // 끝났다고 답하면 로그아웃한다.
    try {
      final saved = await _saved();
      // 기다리는 사이에 다시 로그인했으면 새 회원의 로그인을 건드리지 않는다.
      if (login != _login) return null;
      final expiresAt = DateTime.tryParse(_field(saved, 'expiresAt'));
      if (expiresAt == null || !expiresAt.isAfter(DateTime.now())) {
        await _clear();
        return null;
      }
      return _member(saved?['member']);
    } on MemberError catch (_) {
      if (login == _login) _login++;
      return null;
    }
  }

  @override
  Future<Member> login(
    String email,
    String password, {
    required bool keep,
  }) async => _start(
    await _send('POST', 'auth/login', {
      'email': email,
      'password': password,
      'rememberMe': keep,
      'deviceIdentifier': await _device(),
    }),
  );

  /// 이 기기에서 먼저 로그아웃하고 서버에는 뒤에서 알린다. 서버에 닿지 못해도 토큰이 없어 다시 쓸 수 없다.
  @override
  Future<void> logout() async {
    final access = _access;
    // 기다리는 요청이 만료 답을 받아도 만료 안내를 보이지 않게 먼저 바꾼다.
    _login++;
    _access = null;
    _replaced = null;
    String? refresh;
    try {
      refresh = _field<String?>(await _saved(), 'refreshToken');
    } on MemberError catch (_) {
      // 읽을 수 없어도 아래에서 삭제한다.
    }
    await _clear();
    unawaited(_logoutOnServer(access, refresh));
  }

  Future<void> _logoutOnServer(String? access, String? refresh) async {
    try {
      if (access != null) {
        try {
          await _send('POST', 'auth/logout', null, access);
          return;
        } on MemberError catch (e) {
          if (e != MemberError.signedOut) return;
        }
      }
      if (refresh == null) return;
      final json = await _send('POST', 'auth/refresh', {
        'refreshToken': refresh,
      });
      await _send(
        'POST',
        'auth/logout',
        null,
        _field<String>(json, 'accessToken'),
      );
    } on MemberError catch (_) {
      // 서버의 접속은 기간이 지나면 끝난다.
    }
  }

  @override
  Future<bool> isEmailAvailable(String email) async => _field(
    await _send('POST', 'auth/email-availability', {'email': email}),
    'available',
  );

  @override
  Future<Member> signUp(SignUpInput input) async => _start(
    await _send('POST', 'auth/signup', {
      'email': input.email,
      'password': input.password,
      'name': input.name,
      'phone': input.phone,
      'termsVersions': {
        'service': input.termsVersions[TermsType.service],
        'privacy': input.termsVersions[TermsType.privacyConsent],
        'thirdParty': input.termsVersions[TermsType.thirdParty],
        'marketing': input.termsVersions[TermsType.marketing],
      },
      'isAge14OrOlder': true,
      'marketingPushAgreed': input.marketingPush,
      'marketingSmsAgreed': input.marketingSms,
      'deviceIdentifier': await _device(),
    }),
  );

  @override
  Future<String> findEmail({
    required String name,
    required String phone,
  }) async => _field(
    await _send('POST', 'auth/email-find', {'name': name, 'phone': phone}),
    'maskedEmail',
  );

  @override
  Future<void> sendResetCode(String email) =>
      _send('POST', 'auth/password-reset-codes', {'email': email});

  @override
  Future<void> verifyResetCode(String email, String code) => _send(
    'POST',
    'auth/password-reset-codes/verify',
    {'email': email, 'code': code},
  );

  @override
  Future<Member> resetPassword(
    String email,
    String code,
    String password,
  ) async => _start(
    await _send('POST', 'auth/password-reset', {
      'email': email,
      'code': code,
      'password': password,
      'deviceIdentifier': await _device(),
    }),
  );

  @override
  Future<void> checkPassword(String password) =>
      _signedIn('POST', 'me/password-verification', {'password': password});

  @override
  Future<void> changePassword(String current, String next) => _signedIn(
    'PUT',
    'me/password',
    {'currentPassword': current, 'newPassword': next},
  );

  @override
  Future<void> withdraw({
    required Set<WithdrawReason> reasons,
    required String comment,
  }) async {
    await _signedIn('POST', 'me/withdrawal', {
      'reasons': [for (final reason in reasons) reason.code],
      if (comment.isNotEmpty) 'comment': comment,
    });
    await _clear();
  }

  @override
  Future<Terms> terms(TermsType type) async {
    final json = await _send('GET', 'terms/${_termsCodes[type]}');
    return Terms(
      type: type,
      version: _field(json, 'version'),
      body: _field(json, 'content'),
    );
  }

  @override
  Future<Map<Consent, bool>> consents() async {
    final json = await _signedIn('GET', 'me/consents');
    return {for (final c in Consent.values) c: _field<bool>(json, c.name)};
  }

  @override
  Future<({bool agreed, DateTime? changedAt, String? version})>
  locationConsent() async {
    final json = await _signedIn('GET', 'me/consents');
    return (
      agreed: _field<bool>(json, Consent.location.name),
      changedAt: DateTime.tryParse(
        _field<String?>(json, 'locationChangedAt') ?? '',
      ),
      version: _field<String?>(json, 'locationTermsVersion'),
    );
  }

  @override
  Future<DateTime> saveConsent(
    Consent consent,
    bool agreed, {
    String? termsVersion,
  }) async {
    final json = await _signedIn('PATCH', 'me/consents', {
      'consent': switch (consent) {
        Consent.marketingPush => 'MARKETING_PUSH',
        Consent.marketingSms => 'MARKETING_SMS',
        Consent.location => 'LOCATION',
      },
      'agreed': agreed,
      if (agreed) 'termsVersion': termsVersion,
    });
    final at = DateTime.tryParse(_field(json, 'changedAt'));
    if (at == null) throw MemberError.server;
    return at.toLocal();
  }

  Future<Member> _start(Map<String, dynamic> json) async {
    final member = _member(json['customer']);
    final access = _field<String>(json, 'accessToken');
    final refresh = _field<String>(json, 'refreshToken');
    final expiresAt = _field<String>(json, 'refreshTokenExpiresAt');
    _login++;
    _access = access;
    _replaced = null;
    _session = null;
    await _save({
      'refreshToken': refresh,
      'expiresAt': expiresAt,
      'member': _memberJson(member),
    });
    return member;
  }

  static Map<String, String> _memberJson(Member m) => {
    'email': m.email,
    'name': m.name,
    'phone': m.phone,
  };

  /// 지금 로그인. 저장에 실패해도 앱을 끌 때까지는 이 값을 쓴다.
  Map<String, dynamic>? _session;

  Future<Map<String, dynamic>?> _saved() async {
    if (_session != null) return _session;
    final login = _login;
    final raw = await _store.read(_sessionKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return null;
      if (login == _login) _session = json;
      return json;
    } on FormatException catch (_) {
      return null;
    }
  }

  Future<void> _save(Map<String, dynamic> values) {
    final next = {...?_session, ...values};
    _session = next;
    return _store.write(_sessionKey, jsonEncode(next));
  }

  Future<void> _clear() async {
    _login++;
    _access = null;
    _replaced = null;
    _session = null;
    await _store.write(_sessionKey, null);
  }

  /// 같은 기기로 다시 로그인하면 서버가 앞 접속을 끝낸다. 로그아웃해도 유지한다.
  /// 읽지 못하면 기기 값 없이 로그인한다.
  Future<String?> _device() async {
    try {
      final saved = await _store.read(_deviceKey);
      if (saved != null) return saved;
    } on MemberError catch (_) {
      return null;
    }
    final random = Random.secure();
    final id = [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    await _store.write(_deviceKey, id);
    return id;
  }

  /// 액세스 토큰이 만료됐으면 한 번 갱신하고 다시 부른다. 기다리는 사이에 로그아웃했거나 다른 회원으로 로그인했으면
  /// 다시 부르지 않는다 — 앞 회원의 요청이 새 회원에게 적용되지 않게.
  Future<Map<String, dynamic>> _signedIn(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final login = _login;
    if (_access == null) await _refresh();
    if (login != _login) throw MemberError.signedOut;
    final used = _access;
    try {
      final json = await _send(method, path, body, used);
      if (login != _login) throw MemberError.signedOut;
      return json;
    } on MemberError catch (e) {
      if (e != MemberError.signedOut || login != _login) rethrow;
      // 다른 요청이 이미 갱신했으면 그 토큰을 쓴다.
      if (_access == used) await _refresh();
      if (login != _login) throw MemberError.signedOut;
      try {
        final json = await _send(method, path, body, _access);
        if (login != _login) throw MemberError.signedOut;
        return json;
      } on MemberError catch (e) {
        if (e == MemberError.signedOut && login == _login) await _end();
        rethrow;
      }
    }
  }

  @override
  Future<String?> accessToken({String? expired}) async {
    if (await _saved() == null) return null;
    // 다른 회원의 토큰이 거절됐으면(그사이 로그아웃 · 다시 로그인) 지금 회원의 토큰으로 다시 보내지 않는다.
    if (expired != null && expired != _access && expired != _replaced) {
      return null;
    }
    try {
      if (_access == null || _access == expired) await _refresh();
    } on MemberError catch (e) {
      // 접속이 끝났으면 _refresh 가 로그아웃시켰다. 비회원으로 부른다.
      if (e == MemberError.signedOut) return null;
      rethrow;
    }
    return _access;
  }

  /// 동시에 여러 요청이 만료를 만나도 갱신은 한 번만 한다.
  Future<void> _refresh() {
    final running = _refreshing;
    if (running != null && _refreshingLogin == _login) return running;
    _refreshingLogin = _login;
    final started = _refreshOnce(_login);
    _refreshing = started;
    return started.whenComplete(() {
      if (identical(_refreshing, started)) _refreshing = null;
    });
  }

  Future<void> _refreshOnce(int login) async {
    final token = _field<String?>(await _saved(), 'refreshToken');
    try {
      if (token == null) throw MemberError.signedOut;
      final json = await _send('POST', 'auth/refresh', {'refreshToken': token});
      final access = _field<String>(json, 'accessToken');
      final expiresAt = _field<String>(json, 'refreshTokenExpiresAt');
      if (login != _login) return;
      _replaced = _access;
      _access = access;
      await _save({'expiresAt': expiresAt});
    } on MemberError catch (e) {
      if (e == MemberError.signedOut && login == _login) await _end();
      rethrow;
    }
  }

  Future<void> _end() async {
    final cleared = _clear();
    final login = _login;
    await cleared;
    // 저장소를 비우는 사이에 다시 로그인했으면 새 회원에게 만료를 알리지 않는다.
    if (login == _login) onSignedOut?.call();
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, [
    Map<String, dynamic>? body,
    String? token,
  ]) async {
    final request = http.Request(method, Uri.parse('$_base/pickup/$path'));
    if (token != null) request.headers['authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(_timeout);
    } on Exception catch (_) {
      // 연결 실패 · 시간 초과. 플랫폼마다 예외 종류가 다르다.
      throw MemberError.network;
    }
    Object? json;
    try {
      if (response.bodyBytes.isNotEmpty) {
        json = jsonDecode(utf8.decode(response.bodyBytes));
      }
    } on FormatException catch (_) {
      // 서버 앞단의 오류 화면(HTML)일 수 있다. 아래에서 상태로 가른다.
    }
    final map = json is Map<String, dynamic> ? json : <String, dynamic>{};
    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      // 점검 화면 같은 다른 서버의 답을 성공으로 보지 않는다.
      if (response.bodyBytes.isNotEmpty && json is! Map) {
        throw MemberError.server;
      }
      return map;
    }
    throw _errors[map['code']] ??
        switch (status) {
          400 => MemberError.invalidInput,
          401 => MemberError.signedOut,
          429 => MemberError.tooManyRequests,
          _ => MemberError.server,
        };
  }

  static Member _member(Object? json) => Member(
    email: _field(json, 'email'),
    name: _field(json, 'name'),
    phone: _field(json, 'phone'),
  );

  /// 서버의 답이 약속한 모양이 아니면 앱이 멈추지 않게 서버 오류로 본다.
  static T _field<T>(Object? json, String key) {
    final value = json is Map ? json[key] : null;
    return value is T ? value : throw MemberError.server;
  }
}
