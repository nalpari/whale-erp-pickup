import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../member/member_api.dart';
import '../navigation/app_nav.dart';
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/keep_words.dart';
import '../widgets/layer_sheet.dart';
import '../widgets/small_button.dart';
import '../widgets/store_list.dart';
import 'location.dart';
import 'location_consent.dart';

/// 위치 버튼 문구(F-LOCSET 화면 표시).
String placeLabel(Place? place, {required bool failed}) => switch (place) {
  null when failed => '현재 위치를 확인할 수 없습니다',
  null => '설정한 위치가 없습니다',
  Place(isCurrent: true) => '현재위치 사용 중',
  Place(:final address) => address!,
};

/// 기준 위치를 정한 결과. [failed] 는 현재 위치를 읽으려다 못 읽은 것이다.
typedef Located = ({Place? place, bool failed});

/// 앱을 열 때 · 앱으로 돌아올 때. 동의를 확인한 뒤(LocationConsent.check) 부른다. 묻지 않고, 동의 · 권한이 있으면 현재 위치, 아니면 마지막 주소다.
Future<Located> locate() async {
  final saved = await LocationStore.savedAddress();
  // 동의를 확인하지 못했으면 위치를 읽지 않고, 앱으로 돌아올 때 다시 확인한다.
  if (locationConsent.value == null) {
    return (place: saved, failed: true);
  }
  if (!await _allowed() || !granted(await deviceLocation.permission())) {
    return (place: saved, failed: false);
  }
  final current = await deviceLocation.serviceOn()
      ? await _read(_allowed)
      : null;
  // 읽는 사이 철회 · 일시 중지했으면 실패가 아니라 주소로 돌아간 것이다.
  if (current == null && !await _allowed()) {
    return (place: saved, failed: false);
  }
  return current != null
      ? (place: current, failed: false)
      : (place: saved, failed: true);
}

Future<bool> _allowed() async =>
    locationConsent.value == true && !await LocationStore.paused();

/// 지금 현재 위치를 쓸 수 있는지(동의 · 일시 중지 · 권한 · 기기 위치 서비스).
Future<bool> currentUsable() async =>
    await _allowed() &&
    granted(await deviceLocation.permission()) &&
    await deviceLocation.serviceOn();

/// [keep] 이 거짓이면(읽는 사이 철회 · 일시 중지 · 시트 닫힘) 좌표를 버리고 확인자료도 남기지 않는다.
Future<Place?> _read(Future<bool> Function() keep) async {
  if (!await keep()) return null;
  final generation = locationConsent.generation;
  final member = locationConsent.member;
  final r = await deviceLocation.read();
  // 읽는 사이 회원이나 동의가 바뀌었으면 새 회원이 동의했어도 버린다.
  if (r == null || !await keep() || generation != locationConsent.generation) {
    return null;
  }
  try {
    await LocationStore.record(member: member);
  } catch (e, st) {
    reportLocationError(e, st, 'LocationStore.record');
  }
  return Place.current(
    r.lat,
    r.lng,
    approx: await deviceLocation.approximate(),
  );
}

/// [현재 위치 사용] 이 진행 중인지. OS 권한 창이 닫히면 앱으로 돌아온 것으로 알려 오는데,
/// 그때 홈이 위치를 한 번 더 읽지 않게 한다.
bool locationFlowBusy = false;

/// [현재 위치 사용]: 동의 → 권한 사전 안내 → OS 팝업 → 읽기(F-LOCSET · F-FSTRUN).
/// 고객이 그만두면 place 와 failed 가 모두 비어 있다. [alive] 는 시트가 아직 열려 있는지다.
Future<Located> useCurrentLocation(
  BuildContext context, {
  required bool Function() alive,
}) async {
  locationFlowBusy = true;
  try {
    return await _useCurrentLocation(context, alive);
  } finally {
    locationFlowBusy = false;
  }
}

Future<Located> _useCurrentLocation(
  BuildContext context,
  bool Function() alive,
) async {
  const stop = (place: null, failed: false);
  final agreed = await locationConsent.check();
  if (!alive()) return stop;
  if (agreed == null) {
    appNav.toast('현재 위치를 확인할 수 없습니다.');
    return stop;
  }
  if (!agreed) {
    if (!context.mounted) return stop;
    if (await askLocationConsent(context) == null || !alive()) return stop;
  }
  var p = await deviceLocation.permission();
  if (p == LocationPermission.denied) {
    if (await appNav.layerSheet<bool>(const _PermissionGuide()) != true) {
      return stop;
    }
    p = await deviceLocation.request();
  }
  // 권한 창에서 거부하면 설정으로 안내한다. Android 는 첫 거부가 denied, iOS 는 deniedForever 로 온다.
  if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
    if (await appNav.popup(
      title: '위치 권한이 꺼져 있어 현재 위치를 쓸 수 없습니다.',
      ok: '설정 열기',
    )) {
      await deviceLocation.openAppSettings();
    }
    return stop;
  }
  if (!granted(p)) {
    appNav.toast('현재 위치를 확인할 수 없습니다.');
    return stop;
  }
  if (!await deviceLocation.serviceOn()) {
    if (await appNav.popup(title: '기기의 위치 서비스가 꺼져 있습니다.', ok: '설정 열기')) {
      await deviceLocation.openLocationSettings();
    }
    return stop;
  }
  // 일시 중지 중에 [다시 켜기]로 읽는 것이라 일시 중지는 보지 않는다.
  final place = await _read(
    () async => alive() && locationConsent.value == true,
  );
  if (!alive()) return stop;
  if (place == null) {
    appNav.toast('현재 위치를 확인할 수 없습니다.');
  } else {
    // 일시 중지 중에 눌렀으면 읽은 뒤 다시 켠다(동의는 다시 받지 않는다).
    await LocationStore.setPaused(false);
  }
  return (place: place, failed: place == null);
}

/// 위치 설정 바텀시트가 돌려주는 것: [Place] · [Located] · 아래 셋.
enum LocationAction { search, withdrawn, paused }

class LocationSheet extends StatefulWidget {
  const LocationSheet({
    super.key,
    required this.saved,
    required this.canWithdraw,
    required this.current,
    required this.paused,
    this.late = false,
  });

  final Place? saved;
  final bool canWithdraw;

  /// 지금 기준 위치. 마지막 주소이면 그 줄을 강조한다.
  final Place? current;
  final bool paused;

  /// 정렬 시트의 [가까운 순]에서 열었다. 그 줄 자리에 아래 버튼이나 [다시 켜기] · [일시 중지]가 올 수 있어
  /// 시트 전체가 [answerWait] 뒤에 누른 것을 받는다.
  final bool late;

  /// 앞 시트에서 누른 자리에 뜨는 버튼은, 시트가 올라오고(AppMotion.sheet) 이만큼 지나야 누른 것을 받는다.
  /// 빠르게 두 번 누르면 보지 못한 채 넘어가기 때문이다. 「동작 줄이기」로 올라오는 시간이 0이어도 같다.
  static const answerWait = Duration(milliseconds: 600);

  @override
  State<LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<LocationSheet> {
  var _busy = false;

  Future<void> _current() async {
    setState(() => _busy = true);
    try {
      final r = await useCurrentLocation(context, alive: _alive);
      if (_alive() && (r.place != null || r.failed)) appNav.close(r);
    } on MemberError catch (e) {
      // 동의를 저장하지 못했다. 접속이 끝난 것은 MemberSession 이 알린다.
      if (e != MemberError.signedOut) await appNav.alert(e.message);
    } catch (e, st) {
      reportLocationError(e, st, 'useCurrentLocation');
      appNav.toast('현재 위치를 확인할 수 없습니다.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 읽는 사이 시트를 닫았으면 결과를 버린다(닫히는 중에도 mounted 는 참이다).
  bool _alive() => mounted && (ModalRoute.of(context)?.isCurrent ?? false);

  Future<void> _pause() async {
    try {
      await LocationStore.setPaused(true);
      appNav.close(LocationAction.paused);
    } catch (e, st) {
      reportLocationError(e, st, 'setPaused');
      appNav.toast('일시 중지하지 못했습니다.');
    }
  }

  /// 비회원의 동의 철회. 회원은 환경설정에서 철회한다(F-LOCSET).
  Future<void> _withdraw() async {
    if (!await appNav.popup(
      title: '위치기반서비스 이용 동의를 철회하면 현재 위치를 읽지 않습니다.',
      ok: '철회',
    )) {
      return;
    }
    // 묻는 사이 회원이 됐으면 비회원의 철회가 아니다.
    if (locationConsent.isMember) return;
    try {
      await locationConsent.withdraw();
      appNav.close(LocationAction.withdrawn);
    } catch (e, st) {
      reportLocationError(e, st, 'withdraw');
      appNav.toast('동의를 철회하지 못했습니다.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.saved;
    // 이 시트에서 동의했을 수도 있다.
    final agreed = locationConsent.value == true;
    final canWithdraw =
        widget.canWithdraw || agreed && !locationConsent.isMember;
    final current = widget.current;
    final picked =
        saved != null &&
        current != null &&
        !current.isCurrent &&
        current.address == saved.address;
    return LateTap(
      on: widget.late,
      child: AbsorbPointer(
        absorbing: _busy,
        child: LayerSheet(
          title: '위치 설정',
          bottom: Row(
            spacing: AppSpace.buttons,
            children: [
              Expanded(
                child: AppButton.look(
                  _busy ? '현재 위치를 읽는 중' : '현재 위치 사용',
                  ButtonLook.dark,
                  onTap: _current,
                ),
              ),
              Expanded(
                child: AppButton.look(
                  '주소 검색',
                  ButtonLook.active,
                  onTap: () => appNav.close(LocationAction.search),
                ),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: saved == null
                    ? const EdgeInsets.symmetric(vertical: 42 - itemTrim)
                    : const EdgeInsets.only(top: 24 - itemTrim),
                child: KeepWordsText(
                  '선택한 위치에서 가까운 매장을 보여 줍니다.',
                  textAlign: saved == null ? TextAlign.center : null,
                  style: AppText.item.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColors.sub,
                  ),
                ),
              ),
              // 마지막에 정한 주소 하나(F-LOCSET).
              if (saved != null)
                PlaceRow(
                  saved.address!,
                  selected: picked,
                  onTap: () => appNav.close(saved),
                ),
              // 시안이 없어 작은 버튼으로 보인다.
              if (agreed || canWithdraw)
                Padding(
                  padding: const EdgeInsets.only(bottom: 34 - 24 + itemTrim),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      // 일시 중지(MBR-46): 멈춘 동안은 주소로 찾는다.
                      if (agreed)
                        SmallButton.line(
                          widget.paused ? '다시 켜기' : '일시 중지',
                          onTap: widget.paused ? _current : _pause,
                        ),
                      if (canWithdraw)
                        SmallButton.line('위치기반서비스 동의 철회', onTap: _withdraw),
                    ],
                  ),
                )
              // 마지막 줄과 버튼 사이는 34 다. 줄이 가진 만큼을 뺀다.
              else if (saved != null)
                const SizedBox(height: 34 - 24 + itemTrim),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionGuide extends StatelessWidget {
  const _PermissionGuide();

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: '위치 권한 안내',
    bottom: LateTap(
      child: AppButton.look(
        '계속',
        ButtonLook.active,
        onTap: () => appNav.close(true),
      ),
    ),
    child: const Padding(
      padding: EdgeInsets.only(top: 24 - itemTrim, bottom: 34 - itemTrim),
      child: KeepWordsText('내 주변 매장을 찾기 위해 위치 정보가 필요합니다.', style: AppText.item),
    ),
  );
}

/// [LocationSheet.answerWait] 가 지나야 누른 것을 받는다. [on] 이 아니면 바로 받는다.
class LateTap extends StatefulWidget {
  const LateTap({super.key, this.on = true, required this.child});

  final bool on;
  final Widget child;

  @override
  State<LateTap> createState() => _LateState();
}

class _LateState extends State<LateTap> {
  late var _ready = !widget.on;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!_ready) {
      _timer = Timer(
        LocationSheet.answerWait,
        () => setState(() => _ready = true),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(ignoring: !_ready, child: widget.child);
}
