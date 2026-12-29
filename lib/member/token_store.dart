/// 기기에 저장하는 로그인. 갱신 토큰은 이것만 있으면 로그인되므로 안전한 저장소에만 저장한다(DC-PKTECH 5절).
abstract interface class TokenStore {
  Future<String?> read(String key);

  /// null 이면 삭제한다.
  Future<void> write(String key, String? value);
}

/// 앱을 끄면 없어진다. 시험에서 쓴다.
class MemoryTokenStore implements TokenStore {
  final _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? _values.remove(key) : _values[key] = value;
}
