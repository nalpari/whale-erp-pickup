import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'member_api.dart';
import 'token_store.dart';

/// iOS 는 Keychain, Android 는 Keystore 로 암호화한 저장소에 저장한다.
class SecureTokenStore implements TokenStore {
  static const _storage = FlutterSecureStorage(
    // 이 기기에서만 쓴다 — 백업으로 다른 기기에 옮겨지지 않는다.
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  /// 읽지 못한 것은 저장된 로그인이 없는 것과 다르다. null 을 주면 로그아웃된다.
  @override
  Future<String?> read(String key) async {
    try {
      final value = await _storage.read(key: key);
      return value == '' ? null : value;
    } on PlatformException catch (e) {
      debugPrint('보안 저장소 읽기 실패: ${e.code}');
      throw MemberError.server;
    }
  }

  /// 저장하지 못하면 지금은 로그인되고 다음에 다시 로그인한다. 앞 값이 있으면 앞 회원으로 열리므로 비우고, 삭제하지 못하면
  /// 빈 값으로 덮는다.
  @override
  Future<void> write(String key, String? value) async {
    try {
      await _storage.write(key: key, value: value);
    } on PlatformException catch (e) {
      debugPrint('보안 저장소 쓰기 실패: ${e.code}');
      try {
        await _storage.write(key: key, value: value == null ? '' : null);
      } on PlatformException catch (e) {
        debugPrint('보안 저장소 비우기 실패: ${e.code}');
      }
    }
  }
}
