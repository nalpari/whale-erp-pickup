import 'package:flutter/widgets.dart';

import '../navigation/app_nav.dart';
import '../navigation/screens.dart';
import 'location.dart';
import 'location_consent.dart';
import 'location_sheet.dart';

/// 홈 · 검색 · 즐겨찾기가 함께 쓰는 기준 위치(F-LOCSET). 위치를 읽고 바꾸는 것은 여기서만 한다.
class HomeLocation extends ChangeNotifier {
  Located? _loc;

  /// 아직 읽지 않았으면 null.
  Located? get value => _loc;
  Place? get place => _loc?.place;

  /// 마지막 바뀜이 앱 복귀 때 다시 읽은 것인지. 그때는 화면이 보던 자리 · 개수를 유지한다.
  bool keepView = false;

  /// 처음 현재 위치를 읽는 중이고 마지막 주소가 없다. 홈은 기준 위치 없는 목록을 먼저 보인다.
  bool reading = false;

  /// 바꿀 때마다 올린다. 스스로 읽는 동안 고객이 위치를 정했으면 읽은 값을 버린다.
  int _seq = 0;

  /// 지금 위치가 고객이 고른 주소인지. 현재 위치를 쓰지 못해 대신 쓴 마지막 주소는 아니다.
  bool _chosen = false;
  Future<void>? _relocating;

  void set(Located loc, {bool keepView = false, bool chosen = false}) {
    _seq++;
    _chosen = chosen;
    _loc = loc;
    reading = false;
    this.keepView = keepView;
    notifyListeners();
  }

  /// 묻지 않고 다시 읽는다. 겹쳐 부르면 앞의 것을 기다린다(위치를 두 번 읽지 않는다).
  Future<void> relocate() => _relocating ??= () async {
    final seq = _seq;
    // 처음 읽을 때는 위치를 읽는 동안(최대 10초) 마지막 주소로 목록을 먼저 보인다.
    // 주소가 없으면 기준 위치 없는 목록을 먼저 보인다.
    // 고객이 정한 것이 아니라 seq 를 올리지 않는다 — 읽은 현재 위치가 이어서 바꾼다.
    // 동의를 먼저 확인해야 현재 위치를 읽을지 정할 수 있다.
    await locationConsent.check();
    final pre = _loc == null ? await _preview() : null;
    final early = pre?.saved;
    final shown = pre != null && seq == _seq && _loc == null;
    if (shown) {
      if (early != null) {
        _loc = (place: early, failed: false);
      } else {
        reading = true;
      }
      keepView = false;
      notifyListeners();
    }
    Located r;
    try {
      r = await locate();
    } catch (e, st) {
      reportLocationError(e, st, 'locate');
      r = (place: early, failed: true);
    }
    // 먼저 보인 목록이 현재 위치 기준으로 바뀌면 맨 위부터 보인다.
    if (seq == _seq) set(r, keepView: !shown || r.place == early);
  }().whenComplete(() => _relocating = null);

  /// 현재 위치를 읽을 수 있을 때만 마지막 주소(없으면 saved 가 null). 읽지 않으면 null — locate 가 바로 답한다.
  Future<({Place? saved})?> _preview() async {
    try {
      if (!await currentUsable()) return null;
      return (saved: await LocationStore.savedAddress());
    } catch (e, st) {
      // 먼저 보일 목록을 정하지 못해도 현재 위치 읽기는 이어 간다.
      reportLocationError(e, st, 'preview');
      return null;
    }
  }

  /// 앱으로 돌아오면 현재 위치를 다시 본다 — 그사이 권한이나 기기 위치를 껐을 수 있다.
  /// 고객이 정한 주소는 바꾸지 않는다.
  void onResume() {
    if (locationFlowBusy) return;
    if (place == null || place!.isCurrent || _loc!.failed) {
      relocate();
    } else {
      // 주소를 쓰는 중이어도 다른 기기에서 철회했으면 확인자료를 삭제해야 한다.
      locationConsent.check();
    }
  }

  /// 동의나 회원이 바뀌었다. 동의가 없으면 읽어 둔 현재 위치를 버리고 마지막 주소를 쓴다.
  /// 고객이 정한 주소는 바꾸지 않는다.
  Future<void> onConsent() async {
    if (_chosen) {
      // 위치 시트가 동의 상태를 보이므로 확인만 한다.
      if (locationConsent.value == null) await locationConsent.check();
      return;
    }
    // 바뀌기 전에 시작한 읽기를 버린다.
    var seq = ++_seq;
    if (locationConsent.value != true) {
      final saved = await LocationStore.savedAddress();
      if (seq != _seq) return;
      final off = locationConsent.value == false;
      if (off || (place?.isCurrent ?? false)) {
        set((place: saved, failed: false));
      }
      if (off) return;
    }
    // 위치 시트가 읽는 중이면 그 결과를 쓴다.
    if (locationFlowBusy) return;
    seq = _seq;
    await _relocating;
    if (seq == _seq) await relocate();
  }

  /// 위치 설정 바텀시트(와 주소검색)를 열어 기준 위치를 바꾼다.
  /// [late] 는 정렬 시트에서 열 때다(LocationSheet.late).
  Future<void> open({bool late = false}) async {
    final saved = await LocationStore.savedAddress();
    // 비회원은 약관이 바뀌었거나 서버에 확인하지 못해도 철회할 수 있어야 한다. 회원은 환경설정에서 철회한다(F-APPSET).
    final canWithdraw =
        !locationConsent.isMember &&
        await LocationStore.agreedVersion() != null;
    final paused = await LocationStore.paused();
    final r = await appNav.layerSheet<Object>(
      // 열린 동안 현재 위치를 다시 읽으면 강조도 따라 바뀐다.
      ListenableBuilder(
        listenable: this,
        builder: (_, _) => LocationSheet(
          saved: saved,
          current: place,
          canWithdraw: canWithdraw,
          paused: paused,
          late: late,
        ),
      ),
    );
    switch (r) {
      case Place p:
        set((place: p, failed: false), chosen: true);
      // 현재 위치를 읽지 못하면 앞서 읽은 현재 위치 대신 마지막 주소를 쓴다.
      case (place: final Place? p, failed: final bool f):
        set((place: p ?? saved, failed: f));
      case LocationAction.search:
        final p = await appNav.push<Place>(AppScreen.addressSearch);
        if (p != null) set((place: p, failed: false), chosen: true);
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
