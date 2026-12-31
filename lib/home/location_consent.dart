import 'package:flutter/widgets.dart';

import '../member/member_api.dart';
import '../member/member_scope.dart';
import '../member/screens/terms_sheet.dart';
import '../navigation/app_nav.dart';
import 'location.dart';

/// 위치기반서비스 동의. 회원이면 회원 정보, 비회원이면 기기에 저장한 동의를 쓴다(F-LOCSET).
class LocationConsent extends ChangeNotifier {
  LocationConsent(this.session) : _email = session.value?.email {
    session.addListener(_onMember);
  }

  final MemberSession session;
  String? _email;

  /// 회원의 이메일. 비회원이면 null 이다.
  String? get member => session.value?.email;
  bool get isMember => member != null;

  /// 지금 위치를 읽어도 되는지. 아직 확인하지 않았거나 확인하지 못했으면 null 이고, 읽지 않는다.
  bool? get value => _value;
  bool? _value;

  /// 동의했지만 그 뒤 약관이 바뀌어 다시 동의를 받아야 한다(MBR-46).
  bool get termsChanged => _termsChanged;
  bool _termsChanged = false;

  /// 바뀔 때마다 올린다. 바뀌기 전에 보낸 확인의 답은 쓰지 않는다.
  int get generation => _seq;
  int _seq = 0;

  /// 철회하는 중이거나 저장하지 못했다. 서버에는 동의로 되어 있어도 위치를 읽지 않는다.
  bool _stopped = false;

  /// 회원마다 동의하거나 철회한 횟수. 답을 기다리는 사이 고객이 다시 바꿨는지 가린다. [_seq] 와 달리 로그아웃해도 그대로다.
  final _changes = <String?, int>{};

  int _change(String? email) => _changes[email] = (_changes[email] ?? 0) + 1;

  Future<bool?>? _checking;

  void _set(bool? value) {
    _seq++;
    _checking = null;
    _value = value;
    notifyListeners();
  }

  /// 저장한 동의가 지금 약관 버전의 동의인지 다시 확인한다. 확인하지 못하면 null 이다. 겹쳐 부르면 앞의 것을 기다린다.
  Future<bool?> check() {
    if (_checking case final checking?) return checking;
    late final Future<bool?> checking;
    checking = _check().whenComplete(() {
      if (identical(_checking, checking)) _checking = null;
    });
    return _checking = checking;
  }

  Future<bool?> _check() async {
    final seq = _seq;
    ({bool agreed, bool termsChanged})? saved;
    try {
      saved = await _fetch();
    } on MemberError catch (e) {
      debugPrint('위치 동의 확인: $e');
    } catch (e, st) {
      reportLocationError(e, st, 'LocationConsent.check');
    }
    if (seq != _seq) return _value;
    // 확인하지 못했으면 앞서 확인한 것을 유지한다.
    if (saved != null) _termsChanged = saved.termsChanged;
    final next = _stopped && saved != null ? false : saved?.agreed;
    // 읽어도 되는지가 바뀌었으면 홈이 현재 위치를 버리거나 다시 읽게 알린다.
    if ((_value == true) != (next == true)) {
      _set(next);
    } else {
      _value = next;
    }
    return _value;
  }

  Future<({bool agreed, bool termsChanged})> _fetch() async {
    const no = (agreed: false, termsChanged: false);
    final api = session.api;
    final email = member;
    final seq = _seq;
    final String? version;
    if (email == null) {
      version = await LocationStore.agreedVersion();
    } else {
      final saved = await api.locationConsent();
      // 답을 기다리는 사이 동의나 회원이 바뀌었으면 버릴 답이다. 기기에 저장한 것도 바꾸지 않는다.
      if (seq != _seq) return no;
      if (!saved.agreed) {
        // 철회가 저장된 것을 확인했다. 다른 기기에서 다시 동의하면 읽는다.
        _stopped = false;
        // 다른 기기에서 철회했거나, 이 기기의 철회가 저장되고 답만 끊겼으면 확인자료를 파기하고 일시 중지를 푼다(MBR-46).
        if (saved.changedAt != null &&
            (await LocationStore.unsavedWithdrawal(email) ||
                (await LocationStore.records(member: email)).isNotEmpty)) {
          if (seq != _seq) return no;
          await LocationStore.clearRecords(email);
        }
        if (seq == _seq) await LocationStore.setUnsavedWithdrawal(email, false);
        return no;
      }
      if (await LocationStore.unsavedWithdrawal(email)) return no;
      version = saved.version;
    }
    // 약관이 바뀌었으면 다시 동의를 받는다(MBR-46).
    if (version == null) return no;
    final same = version == (await api.terms(TermsType.location)).version;
    return (agreed: same, termsChanged: !same);
  }

  /// 화면에 보인 약관 [version] 에 동의한다. 저장한 시각을 준다.
  Future<DateTime> agree(String version) async {
    final seq = _seq;
    final email = member;
    final change = _change(email);
    final DateTime at;
    if (email != null) {
      at = await session.api.saveConsent(
        Consent.location,
        true,
        termsVersion: version,
      );
      // 답을 기다리는 사이 철회했으면 그 표시를 지우지 않는다. 로그아웃만 했으면 지운다.
      if (change == _changes[email]) {
        await LocationStore.setUnsavedWithdrawal(email, false);
      }
    } else {
      at = await LocationStore.agree(version);
    }
    // 그사이 로그아웃했으면 지금 고객의 동의가 아니다.
    if (seq == _seq) {
      _stopped = false;
      _termsChanged = false;
      _set(true);
    }
    return at;
  }

  /// 회원이 철회하면 이 기기의 비회원 동의도 함께 철회한다(F-LOCSET). 로그아웃한 뒤 묻지 않고 위치를 읽지 않게 한다.
  /// 회원은 서버의 답을 기다리지 않고 먼저 위치 읽기를 멈춘다. 저장하지 못하면 [MemberError] 를 던지고, 앱을 다시 켜거나
  /// 다시 로그인해도 서버에 저장하거나 다시 동의할 때까지 이 기기에서 위치를 읽지 않는다.
  Future<DateTime> withdraw() async {
    final email = member;
    final change = _change(email);
    // 읽는 중인 위치가 확인자료를 다시 쓰지 않게 먼저 멈춘다.
    _stopped = email != null;
    _termsChanged = false;
    _set(false);
    if (email == null) return LocationStore.withdraw();
    final seq = _seq;
    await _onDevice(() => LocationStore.setUnsavedWithdrawal(email, true));
    await _onDevice(() async {
      if (await LocationStore.agreedVersion() != null) {
        await LocationStore.withdraw(keepPaused: true);
      } else {
        await LocationStore.clearRecords(null);
      }
    });
    final at = await session.api.saveConsent(Consent.location, false);
    // 파기하지 못하면 철회 표시를 그대로 두어 다음에 확인할 때 다시 파기한다.
    if (change == _changes[email]) {
      await _onDevice(() async {
        await LocationStore.clearRecords(email);
        // 파기하는 사이 다시 철회했으면 그 표시다.
        if (change != _changes[email]) return;
        await LocationStore.setUnsavedWithdrawal(email, false);
      });
    }
    if (seq == _seq) {
      _stopped = false;
      // 저장하기 전에 보낸 확인의 답을 버린다.
      _set(false);
    }
    return at;
  }

  /// 기기 저장이 실패해도 서버에 철회를 저장하도록 보고만 하고 이어 간다.
  Future<void> _onDevice(Future<void> Function() save) async {
    try {
      await save();
    } catch (e, st) {
      reportLocationError(e, st, 'LocationConsent.withdraw');
    }
  }

  /// 회원 탈퇴. 읽는 중인 위치가 확인자료를 다시 쓰지 않게 먼저 멈춘다.
  Future<void> purge() async {
    _stopped = true;
    _set(false);
    if (member case final email?) {
      await LocationStore.setUnsavedWithdrawal(email, false);
    }
    await LocationStore.purge();
  }

  void _onMember() {
    final email = session.value?.email;
    if (email == _email) return;
    final signedIn = _email == null;
    _email = email;
    _stopped = false;
    _termsChanged = false;
    _set(null);
    if (signedIn) _offer();
  }

  /// 비회원 때 동의한 기기에서 처음 로그인하면 계정에도 적용할지 한 번 묻는다. 회원에게 동의나 철회 기록이 있거나
  /// 그사이 약관이 바뀌었으면 묻지 않는다(F-LOCSET).
  Future<void> _offer() async {
    final seq = _seq;
    try {
      final version = await LocationStore.agreedVersion();
      if (version == null || await LocationStore.offered()) return;
      final saved = await session.api.locationConsent();
      if (saved.agreed || saved.changedAt != null) return;
      final now = await session.api.terms(TermsType.location);
      if (now.version != version) return;
      // 로그인 화면이 닫힌 뒤에 묻는다. 그사이 로그아웃했거나 동의를 바꿨으면 묻지 않는다.
      await WidgetsBinding.instance.endOfFrame;
      if (seq != _seq) return;
      final apply = await appNav.confirm(
        '이 기기에서 동의한 위치 서비스 이용을 내 계정에도 적용할까요?',
        cancel: '적용 안 함',
        ok: '적용',
      );
      if (seq != _seq) return;
      if (apply) {
        try {
          // 묻는 사이 다른 기기에서 동의하거나 철회했으면 그 값을 바꾸지 않는다.
          final latest = await session.api.locationConsent();
          if (seq != _seq) return;
          if (latest.agreed || latest.changedAt != null) {
            _set(null);
            return;
          }
          await agree(version);
        } on MemberError catch (e) {
          if (e != MemberError.signedOut) await appNav.alert(e.message);
          return;
        }
      }
      await LocationStore.setOffered();
    } on MemberError catch (e) {
      // 묻기 전에 실패했으면 다음 로그인 때 묻는다. 접속이 끝난 것은 MemberSession 이 알린다.
      debugPrint('위치 동의 이어받기: $e');
    } catch (e, st) {
      reportLocationError(e, st, 'LocationConsent.offer');
    }
  }

  @override
  void dispose() {
    session.removeListener(_onMember);
    super.dispose();
  }
}

/// 앱을 시작할 때 만든다(main.dart).
late LocationConsent locationConsent;

/// 위치기반서비스 이용약관을 보이고 동의를 받아 저장한다. 그사이 약관이 바뀌었으면 새 약관으로 다시 받는다(MBR-47).
/// 동의하지 않으면 null 이다.
Future<DateTime?> askLocationConsent(BuildContext context) async {
  final member = locationConsent.member;
  while (true) {
    if (!context.mounted) return null;
    final terms = await showTermsSheet(
      context,
      TermsType.location,
      agree: true,
      late: true,
    );
    // 약관을 보는 사이 로그아웃했거나 회원이 바뀌었으면 지금 고객의 동의가 아니다.
    if (terms == null || locationConsent.member != member) return null;
    try {
      return await locationConsent.agree(terms.version);
    } on MemberError catch (e) {
      if (e != MemberError.termsChanged || !context.mounted) rethrow;
      await appNav.alert(e.message);
    }
  }
}
