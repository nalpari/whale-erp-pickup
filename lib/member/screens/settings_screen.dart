import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' show LocationPermission;

import '../../home/location.dart';
import '../../home/location_consent.dart';
import '../../navigation/app_nav.dart';
import '../../navigation/screen_frame.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../member_api.dart';
import '../member_scope.dart';
import 'my_page.dart';
import 'terms_sheet.dart';

/// 환경설정(F-APPSET). 토글을 누르면 바로 저장한다.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<Consent, bool>? _values;

  /// 마지막으로 받은 마케팅 약관. 바뀐 것을 알면 비운다.
  Terms? _marketing;
  bool _busy = false;

  /// 기기의 위치 권한이 꺼져 있는지.
  bool _locationOff = false;

  /// 권한 창을 더 띄울 수 없어 기기 설정에서만 켤 수 있는지. Android 의 checkPermission 은 이 상태를 알려 주지
  /// 않아(늘 denied) 요청한 결과를 기억한다.
  bool _settingsOnly = false;

  /// 권한 창의 답을 기다리는 중. Android 는 겹쳐 요청하면 앞 요청의 답이 오지 않는다.
  bool _asking = false;

  /// 기기 설정에서 권한을 바꾸고 돌아오면 다시 확인한다.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // Android 는 요청이 취소되면 답을 주지 않으므로 돌아올 때 푼다.
        _asking = false;
        _checkPermission();
      },
    );
    _load();
    _checkPermission();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async =>
      _showPermission(await deviceLocation.permission());

  void _showPermission(LocationPermission permission, {bool asked = false}) {
    if (!mounted) return;
    setState(() {
      _locationOff =
          permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever;
      if (!_locationOff) _settingsOnly = false;
      // iOS 는 한 번만 묻는다. 물은 뒤에도 denied 면 사용이 제한된 기기다.
      if (permission == LocationPermission.deniedForever ||
          asked &&
              _locationOff &&
              defaultTargetPlatform == TargetPlatform.iOS) {
        _settingsOnly = true;
      }
    });
  }

  Future<void> _allowLocation() async {
    if (_settingsOnly) {
      await deviceLocation.openAppSettings();
      return;
    }
    if (_asking) return;
    _asking = true;
    try {
      _showPermission(await deviceLocation.request(), asked: true);
    } finally {
      _asking = false;
    }
  }

  Future<void> _load() async {
    final api = MemberScope.read(context).api;
    final values = await loadOrLeave(this, api.consents);
    if (values == null || !mounted) return;
    // 다른 기기에서 바꿨으면 홈도 맞춘다.
    if (values[Consent.location] != locationConsent.value) {
      unawaited(
        locationConsent.check().then((_) {
          if (mounted) setState(() {});
        }),
      );
    }
    setState(() => _values = values);
    try {
      final terms = await api.terms(TermsType.marketing);
      _marketing ??= terms;
    } on MemberError catch (_) {
      // 약관을 받지 못해도 동의를 끌 수 있다. 켤 때 약관을 다시 받아 보인다.
    }
  }

  Future<void> _change(Consent consent, bool agreed) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final at = await _save(consent, agreed);
      if (at == null || !mounted) return;
      setState(() => _values![consent] = agreed);
      appNav.toast(
        consent == Consent.location
            ? '저장되었습니다.'
            : '저장되었습니다.\n${consent.title} ${agreed ? '' : '철회 '}· ${_format(at)}',
      );
    } on MemberError catch (e) {
      if (e == MemberError.signedOut) {
        // 접속이 끝난 것은 MemberSession 이 알리지만, 철회가 저장되지 않은 것은 따로 알려야 한다.
        if (consent == Consent.location && !agreed) {
          await appNav.alert(
            '위치기반서비스 동의 철회가 저장되지 않았습니다. 다시 로그인한 뒤 환경설정에서 꺼 주세요.',
          );
        }
      } else if (mounted) {
        await appNav.alert(e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 위치기반서비스는 약관을 보이고 동의를 받은 뒤 켠다(MBR-46). 마케팅은 화면을 열 때의 약관으로 동의하고, 그사이
  /// 바뀌었으면 새 약관을 보이고 다시 받는다(MBR-47). 동의하지 않으면 null 이다.
  Future<DateTime?> _save(Consent consent, bool agreed) async {
    if (consent == Consent.location) {
      return agreed
          ? await askLocationConsent(context)
          : await locationConsent.withdraw();
    }
    final api = MemberScope.read(context).api;
    if (!agreed) return api.saveConsent(consent, false);
    var terms = _marketing;
    while (true) {
      if (terms == null) {
        if (!mounted) return null;
        terms = await showTermsSheet(context, TermsType.marketing, agree: true);
        if (terms == null) return null;
      }
      try {
        final at = await api.saveConsent(
          consent,
          true,
          termsVersion: terms.version,
        );
        _marketing = terms;
        return at;
      } on MemberError catch (e) {
        if (e != MemberError.termsChanged || !mounted) rethrow;
        terms = _marketing = null;
        await appNav.alert(e.message);
      }
    }
  }

  String _format(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final values = _values;
    return ScreenFrame(
      screen: AppScreen.settings,
      busy: _busy,
      background: Colors.white,
      child: values == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              children: [
                for (final consent in Consent.values)
                  Container(
                    constraints: const BoxConstraints(minHeight: 76),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.line)),
                    ),
                    child: MergeSemantics(
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(consent.title, style: AppText.body),
                          ),
                          Switch(
                            value: values[consent]!,
                            onChanged: _busy
                                ? null
                                : (v) => _change(consent, v),
                          ),
                        ],
                      ),
                    ),
                  ),
                // 꺼 두지 않고도 바뀐 약관에 바로 동의한다. 스위치로는 철회한다.
                if (values[Consent.location]! &&
                    locationConsent.termsChanged) ...[
                  const SizedBox(height: 18),
                  const Text(
                    '위치기반서비스 이용약관이 바뀌어 다시 동의해야 현재 위치를 쓸 수 있습니다.',
                    style: AppText.body,
                  ),
                  const SizedBox(height: 12),
                  AppButton.soft(
                    '바뀐 약관 보기',
                    onTap: _busy ? null : () => _change(Consent.location, true),
                  ),
                ],
                if (_locationOff) ...[
                  const SizedBox(height: 18),
                  const Text(
                    '기기 설정에서 위치정보 권한이 꺼져 있어 위치정보 서비스를 쓸 수 없습니다.',
                    style: AppText.body,
                  ),
                  const SizedBox(height: 12),
                  AppButton.soft(
                    _settingsOnly ? '기기 설정 열기' : '위치 권한 허용',
                    onTap: _allowLocation,
                  ),
                ],
              ],
            ),
    );
  }
}

/// 약관 및 정책(F-TERMSV). 항목을 누르면 바텀시트로 본문을 연다.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) => ScreenFrame(
    screen: AppScreen.terms,
    background: Colors.white,
    child: ListView(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      children: [
        for (final type in TermsType.values.where((t) => t.inPolicyList))
          MenuRow(type.title, onTap: () => showTermsSheet(context, type)),
      ],
    ),
  );
}
