import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screen_frame.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = MemberScope.read(context).api;
    final values = await loadOrLeave(this, api.consents);
    if (values == null || !mounted) return;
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
      if (mounted && e != MemberError.signedOut) await appNav.alert(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 위치기반서비스는 약관을 보이고 동의를 받은 뒤 켠다(MBR-46). 마케팅은 화면을 열 때의 약관으로 동의하고, 그사이
  /// 바뀌었으면 새 약관을 보이고 다시 받는다(MBR-47). 동의하지 않으면 null 이다.
  Future<DateTime?> _save(Consent consent, bool agreed) async {
    final api = MemberScope.read(context).api;
    if (!agreed) return api.saveConsent(consent, false);
    final isLocation = consent == Consent.location;
    var terms = isLocation ? null : _marketing;
    while (true) {
      if (terms == null) {
        if (!mounted) return null;
        terms = await showTermsSheet(
          context,
          isLocation ? TermsType.location : TermsType.marketing,
          agree: true,
        );
        if (terms == null) return null;
      }
      try {
        final at = await api.saveConsent(
          consent,
          true,
          termsVersion: terms.version,
        );
        if (!isLocation) _marketing = terms;
        return at;
      } on MemberError catch (e) {
        if (e != MemberError.termsChanged || !mounted) rethrow;
        terms = null;
        if (!isLocation) _marketing = null;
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
