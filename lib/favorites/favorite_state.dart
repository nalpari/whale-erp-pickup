import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../home/home_models.dart';
import '../navigation/app_nav.dart';
import '../navigation/screens.dart';

/// 비회원이 회원 기능을 눌렀을 때(FAV-01 · F-STRLST).
void askLogin() => appNav.push<bool>(AppScreen.login);

/// 찜 여부와 찜 수(PL-FAVSTR). 점포 메인 · 즐겨찾기 · 홈 · 검색이 이 값을 함께 보여 준다.
class FavoriteState extends ChangeNotifier {
  final _fav = <int, bool>{};
  final _count = <int, int>{};

  /// 서버가 마지막으로 받은 찜 여부 · 수. 실패하면 이 모양으로 되돌린다.
  final _done = <int, (bool, int)>{};
  final _sending = <int>{};

  /// 누를 때마다 올린다. 누르기 전에 보낸 요청의 응답은 그 점포에 쓰지 않는다.
  int version = 0;
  final _changedAt = <int, int>{};

  /// 전송이 끝날 때마다 올린다. 열려 있는 즐겨찾기 목록이 다시 받는 신호다.
  int settled = 0;

  /// 회원이 바뀔 때마다 올린다. 앞 회원이 보낸 요청의 결과는 쓰지 않는다.
  int _member = 0;
  int _clearedAt = 0;

  /// 로그인 · 로그아웃 · 탈퇴로 회원이 바뀌었다. 앞 회원의 찜 여부를 버린다(찜 수는 모두의 값이라 유지한다).
  void clear() {
    _member++;
    _clearedAt = ++version;
    _fav.clear();
    _sending.clear();
    _done.updateAll((_, d) => (false, d.$2));
    for (final MapEntry(:key, :value) in _done.entries) {
      _count[key] = value.$2;
    }
    notifyListeners();
  }

  /// 모르면 null(비회원이거나 아직 받지 않음).
  bool? isFav(int id) => _fav[id];
  int count(int id, int server) => _count[id] ?? server;

  /// 서버에서 받은 값. [since] 는 요청을 보내기 직전의 [version] 이다.
  /// 그 뒤에 누른 점포 · 보내는 중인 점포는 건너뛴다(눌러서 바꾼 모양을 유지한다).
  void seen(
    Iterable<({int id, int count, bool? fav})> items, {
    required int since,
  }) {
    for (final i in items) {
      if (_sending.contains(i.id) || (_changedAt[i.id] ?? 0) > since) continue;
      _count[i.id] = i.count;
      if (i.fav != null && since >= _clearedAt) _fav[i.id] = i.fav!;
      _done[i.id] = (_fav[i.id] ?? false, i.count);
    }
    notifyListeners();
  }

  /// 바로 ☆ · ★ 와 수를 바꾸고 서버에 보낸다(FAV-02 · FAV-07). [seen] 으로 받은 점포만 누른다.
  void toggle(int id) {
    final want = !(_fav[id] ?? false);
    _changedAt[id] = ++version;
    _fav[id] = want;
    _count[id] = _count[id]! + (want ? 1 : -1);
    notifyListeners();
    if (_sending.add(id)) _send(id);
  }

  /// 보내는 중에 또 누르면 끝난 뒤 마지막 모양으로 한 번 더 보낸다.
  Future<void> _send(int id) async {
    final member = _member;
    try {
      while (_fav[id] != _done[id]!.$1) {
        final want = _fav[id]!;
        await (want ? FavoriteApi.add(id) : FavoriteApi.remove(id));
        if (member != _member) return;
        _done[id] = (want, _done[id]!.$2 + (want ? 1 : -1));
      }
    } on ApiException catch (e) {
      if (member != _member) return;
      // 100개 초과(409) · 없는 점포(404) · 연결 실패 모두 서버 문구를 보인다.
      final (fav, count) = _done[id]!;
      _fav[id] = fav;
      _count[id] = count;
      notifyListeners();
      appNav.toast(e.message);
    } finally {
      if (member == _member) {
        _sending.remove(id);
        // 보내는 중에 출발한 조회의 응답도 쓰지 않는다.
        _changedAt[id] = ++version;
        settled++;
        notifyListeners();
      }
    }
  }
}

/// 테스트에서 시험마다 새로 만든다.
var favorites = FavoriteState();

/// 내 찜 한 줄(`GET /pickup/me/favorites`).
typedef FavoriteItem = ({StoreSummary store, DateTime at});

abstract final class FavoriteApi {
  static Future<List<FavoriteItem>> list(String q) => parsed(
    'GET /pickup/me/favorites',
    () => api.get('/pickup/me/favorites', query: q.isEmpty ? null : {'q': q}),
    (j) => items(
      j,
      (i) => (
        store: StoreSummary.fromJson(i),
        at: DateTime.parse(i['favoritedAt'] as String),
      ),
    ),
  );

  static Future<void> add(int id) => api.put('/pickup/me/favorites/$id');
  static Future<void> remove(int id) => api.delete('/pickup/me/favorites/$id');
}
