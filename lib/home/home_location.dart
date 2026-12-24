import 'package:flutter/foundation.dart';

import '../navigation/app_nav.dart';
import '../navigation/screens.dart';
import 'location.dart';
import 'location_sheet.dart';

/// 홈 · 검색 · 즐겨찾기가 함께 쓰는 기준 위치(F-LOCSET). 위치를 읽고 바꾸는 것은 여기서만 한다.
class HomeLocation extends ChangeNotifier {
  Located? _loc;

  /// 아직 읽지 않았으면 null.
  Located? get value => _loc;
  Place? get place => _loc?.place;

  /// 마지막 바뀜이 앱 복귀 때 다시 읽은 것인지. 그때는 화면이 보던 자리 · 개수를 유지한다.
  bool keepView = false;

  /// 바꿀 때마다 올린다. 스스로 읽는 동안 고객이 위치를 정했으면 읽은 값을 버린다.
  int _seq = 0;
  Future<void>? _relocating;

  void set(Located loc, {bool keepView = false}) {
    _seq++;
    _loc = loc;
    this.keepView = keepView;
    notifyListeners();
  }

  /// 묻지 않고 다시 읽는다. 겹쳐 부르면 앞의 것을 기다린다(위치를 두 번 읽지 않는다).
  Future<void> relocate() => _relocating ??= () async {
    final seq = _seq;
    Located r;
    try {
      r = await locate();
    } catch (e, st) {
      reportLocationError(e, st, 'locate');
      r = (place: null, failed: true);
    }
    if (seq == _seq) set(r, keepView: true);
  }().whenComplete(() => _relocating = null);

  /// 앱으로 돌아오면 현재 위치를 다시 본다 — 그사이 권한이나 기기 위치를 껐을 수 있다.
  /// 고객이 정한 주소는 바꾸지 않는다.
  void onResume() {
    if (locationFlowBusy) return;
    if (place == null || place!.isCurrent || _loc!.failed) relocate();
  }

  /// 동의를 철회하면(위치 시트 · 환경설정 · 탈퇴) 읽어 둔 현재 위치를 버리고 마지막 주소를 쓴다.
  Future<void> onWithdrawn() async {
    if (!(place?.isCurrent ?? true)) return;
    final saved = await LocationStore.savedAddress();
    if (place?.isCurrent ?? true) set((place: saved, failed: false));
  }

  /// 위치 설정 바텀시트(와 주소검색)를 열어 기준 위치를 바꾼다.
  Future<void> open() async {
    final saved = await LocationStore.savedAddress();
    final agreed = await LocationStore.agreed();
    final paused = await LocationStore.paused();
    final r = await appNav.sheet<Object>(
      LocationSheet(saved: saved, agreed: agreed, paused: paused),
      drag: true,
    );
    switch (r) {
      case Place p:
        set((place: p, failed: false));
      // 현재 위치를 읽지 못하면 앞서 읽은 현재 위치 대신 마지막 주소를 쓴다.
      case (place: final Place? p, failed: final bool f):
        set((place: p ?? saved, failed: f));
      case LocationAction.search:
        final p = await appNav.push<Place>(AppScreen.addressSearch);
        if (p != null) set((place: p, failed: false));
      // 처음 읽는 중(값 없음)이어도 바꿔서 늦게 끝난 읽기를 버리게 한다.
      case LocationAction.withdrawn || LocationAction.paused:
        if (place?.isCurrent ?? true) set((place: saved, failed: false));
    }
    // 시트에서 위치 서비스 · 권한이 꺼진 것을 확인했으면 앞서 읽은 현재 위치를 더 쓰지 않는다.
    if ((place?.isCurrent ?? false) && !await currentUsable()) {
      set((place: saved, failed: true));
    }
  }
}

/// 테스트에서 시험마다 새로 만든다.
var homeLocation = HomeLocation();
