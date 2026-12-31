import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../home/location_sheet.dart';
import '../../navigation/app_nav.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form_parts.dart';
import '../member_api.dart';
import '../member_scope.dart';

/// 본문을 불러오는 중인 화면. 한 화면에서 연달아 누르면 바텀시트가 여러 장 열린다.
ModalRoute<Object?>? _loading;

/// 불러오는 중인 약관을 열지 않는다. 화면을 바꿀 요청(회원가입)을 보내기 전에 부른다.
void cancelTermsSheet() => _loading = null;

/// 불러온 뒤에도 누른 화면이 맨 위에 있을 때만 바텀시트를 연다.
Future<T?> _load<T>(BuildContext context, Future<T> Function() work) async {
  final route = ModalRoute.of(context);
  if (_loading != null && _loading == route) return null;
  _loading = route;
  try {
    final value = await work();
    return context.mounted && _loading == route && route?.isCurrent != false
        ? value
        : null;
  } on MemberError catch (e) {
    if (context.mounted && _loading == route && route?.isCurrent != false) {
      await appNav.alert(e.message);
    }
    return null;
  } finally {
    if (_loading == route) _loading = null;
  }
}

/// 약관 본문 바텀시트. [agree] 면 [동의] 버튼이 있고, 누르면 동의한 약관을 준다. 아니면 null 이다.
/// [late] 면 [동의] 가 앞에서 누른 자리에 떠도 눌리지 않게 잠시 뒤에 받는다.
/// [shown] 을 주면 새로 받지 않고 그 본문을 보인다.
Future<Terms?> showTermsSheet(
  BuildContext context,
  TermsType type, {
  bool agree = false,
  bool late = false,
  Terms? shown,
}) async {
  if (type == TermsType.openSource) {
    await _showLicenses(context);
    return null;
  }
  final api = MemberScope.read(context).api;
  final terms = shown ?? await _load(context, () => api.terms(type));
  if (terms == null) return null;
  final agreed = await appNav.sheet<bool>(
    SheetBody(
      title: type.title,
      children: [
        for (final line in terms.body.split('\n'))
          line.startsWith('## ')
              ? Padding(
                  padding: const EdgeInsets.only(top: 18, bottom: 6),
                  child: Text(line.substring(3), style: AppText.label),
                )
              : Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    line.startsWith('- ') ? '• ${line.substring(2)}' : line,
                    style: AppText.body,
                  ),
                ),
        const SizedBox(height: 24),
        if (agree) ...[
          LateTap(
            on: late,
            child: AppButton('동의', onTap: () => appNav.close(true)),
          ),
          const SizedBox(height: 8),
        ],
        AppButton.outline('닫기', onTap: () => appNav.close(false)),
      ],
    ),
  );
  return agreed == true ? terms : null;
}

/// 앱에 실제로 포함된 패키지와 라이선스. Flutter 가 빌드할 때 모은 목록이다.
Future<void> _showLicenses(BuildContext context) async {
  final licenses = await _load(context, () async {
    final found = <String, List<LicenseEntry>>{};
    await for (final entry in LicenseRegistry.licenses) {
      for (final package in entry.packages) {
        found.putIfAbsent(package, () => []).add(entry);
      }
    }
    return found;
  });
  if (licenses == null) return;
  final packages = licenses.keys.toList()..sort();
  await _showList(TermsType.openSource.title, packages.length, (i) {
    final package = packages[i];
    return TextButton(
      style: TextButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: EdgeInsets.zero,
        foregroundColor: AppColors.ink,
      ),
      onPressed: () {
        final lines = [
          for (final entry in licenses[package]!)
            for (final p in entry.paragraphs) p.text,
        ];
        _showList(
          package,
          lines.length,
          (i) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(lines[i], style: AppText.note),
          ),
        );
      },
      child: Text(package),
    );
  });
}

/// 본문이 아주 길어 보이는 줄만 그린다.
Future<void> _showList(String title, int count, Widget Function(int) row) =>
    appNav.sheet<void>(
      Builder(
        builder: (context) => SheetBody(
          title: title,
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.6,
              child: ListView.builder(
                itemCount: count,
                itemBuilder: (_, i) => row(i),
              ),
            ),
            const SizedBox(height: 16),
            AppButton.outline('닫기', onTap: appNav.close),
          ],
        ),
      ),
    );
