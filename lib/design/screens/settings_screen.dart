import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/format.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/layer_sheet.dart';
import '../../widgets/select_options.dart';
import '../../widgets/top_nav.dart';
import '../store_parts.dart';

/// 처음 상태. 시안처럼 마케팅 Push 알림만 켜져 있다.
List<bool> sampleSettings() => [true, false, false];

/// 환경설정(Figma 46:3415). 모양과 문구는 시안, 동작은 명세(F-APPSET · PL-MEMBER)를 따른다.
class SettingsSampleScreen extends StatefulWidget {
  const SettingsSampleScreen({super.key, this.values});

  /// 마케팅 Push · 마케팅 문자 · 위치기반서비스의 켜짐. 바꾸면 이 목록에 바로 저장한다.
  final List<bool>? values;

  @override
  State<SettingsSampleScreen> createState() => _SettingsSampleScreenState();
}

class _SettingsSampleScreenState extends State<SettingsSampleScreen> {
  static const _names = ['마케팅 Push 알림 동의', '마케팅 문자(SMS) 수신 동의', '위치기반서비스 이용동의'];
  static const _location = 2;

  late final _values = widget.values ?? sampleSettings();

  Future<void> _change(int i, bool on) async {
    // 위치기반서비스는 약관에 동의해야 켜진다(MBR-46).
    if (i == _location && on) {
      final agreed = await appNav.layerSheet<bool>(const _TermsSheet());
      if (agreed != true || !mounted) return;
    }
    setState(() => _values[i] = on);
    // 마케팅은 바꾼 항목과 일시를 함께 알린다(MBR-44).
    appNav.toast(
      i == _location
          ? '저장되었습니다.'
          : '저장되었습니다.\n'
                '${_names[i]}${on ? '' : ' 철회'} · ${dateClock(DateTime.now())}',
    );
  }

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: TopNav(title: '환경설정', onBack: appNav.back),
    sections: [
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, name) in _names.indexed) ...[
              if (i > 0) ...[
                const SizedBox(height: 10),
                const ColoredBox(
                  color: AppColors.tabLine,
                  child: SizedBox(height: 1),
                ),
              ],
              SettingRow(
                name,
                value: _values[i],
                onChanged: (on) => _change(i, on),
              ),
            ],
            const SizedBox(height: 14),
            // 실제 앱은 기기의 위치 권한이 꺼져 있을 때만 보인다(F-APPSET).
            KeepWordsText(
              '가까운 매장을 찾으려면 기기 설정에서 위치정보 권한을 허용해 주세요.',
              style: AppText.item.copyWith(fontSize: 16, letterSpacing: -0.4),
            ),
          ],
        ),
      ),
    ],
  );
}

/// 위치기반서비스를 켤 때의 동의. 시안에 없어 기존 시트 모양을 쓴다. [동의]면 true 를 준다.
/// 본문이 길면 본문만 스크롤하고 버튼은 늘 보인다.
class _TermsSheet extends StatelessWidget {
  const _TermsSheet();

  /// 닫히는 동안 다시 눌러도 아래 화면이 닫히지 않게 한다.
  static void _close(BuildContext context, bool agreed) {
    if (ModalRoute.isCurrentOf(context) ?? true) appNav.close(agreed);
  }

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: '위치기반서비스 이용약관',
    bottom: Row(
      spacing: 6,
      children: [
        Expanded(
          child: AppButton.look(
            '취소',
            ButtonLook.line,
            onTap: () => _close(context, false),
          ),
        ),
        Expanded(
          child: AppButton.look(
            '동의',
            ButtonLook.active,
            onTap: () => _close(context, true),
          ),
        ),
      ],
    ),
    child: const Padding(
      padding: EdgeInsets.only(top: 24 - itemTrim, bottom: 34 - itemTrim),
      child: KeepWordsText('약관 본문은 준비 중입니다.', style: AppText.item),
    ),
  );
}
