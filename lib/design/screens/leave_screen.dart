import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/choice_box.dart';
import '../../widgets/input_box.dart';
import '../../widgets/input_text.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/select_options.dart';
import '../../widgets/top_nav.dart';
import '../sample_member.dart';
import '../store_parts.dart';
import 'home_tabs.dart';

/// 회원탈퇴(Figma 46:3131). 모양과 문구는 시안, 동작은 명세(F-WTHDRW · PL-MEMBER)를 따른다.
class LeaveSampleScreen extends StatefulWidget {
  const LeaveSampleScreen({
    super.key,
    this.member = const SampleMember(),
    this.blocked = false,
  });

  final SampleMember member;

  /// 진행 중인 주문이나 끝나지 않은 환불이 있어 탈퇴할 수 없는 상태(MBR-36).
  final bool blocked;

  @override
  State<LeaveSampleScreen> createState() => _LeaveSampleScreenState();
}

class _LeaveSampleScreenState extends State<LeaveSampleScreen> {
  static const _max = 200;
  static const _reasons = [
    '이용할 수 있는 점포 부족',
    '앱 사용이 불편하거나 어려움',
    '유사한 타 서비스 이용',
    '개인정보 변경으로 인한 재가입',
  ];

  final _text = TextEditingController();
  final _picked = <String>{};
  bool _agreed = false;

  /// 유의사항 확인 없이 탈퇴를 눌렀다.
  bool _missing = false;

  bool get _dirty =>
      _picked.isNotEmpty || _agreed || _text.text.trim().isNotEmpty;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  static void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  /// 탈퇴 이유는 선택이고 유의사항 확인만 필수다(MBR-40).
  Future<void> _leave() async {
    _unfocus();
    if (!_agreed) return setState(() => _missing = true);
    if (widget.blocked) {
      await appNav.popup(title: '진행 중인 주문이나 환불이 있어 탈퇴할 수 없습니다.', cancel: null);
      return;
    }
    // 어떻게 닫아도 이동 기록을 비우고 홈을 연다(NAV-10).
    await appNav.popup(title: '회원탈퇴가 완료되었습니다.', cancel: null);
    openHome();
  }

  @override
  Widget build(BuildContext context) => BackScope(
    screen: AppScreen.search,
    dirty: _dirty,
    askLeave: askLeave,
    child: SampleFrame(
      header: TopNav(title: '회원탈퇴', onBack: appNav.back),
      line: false, // 시안에 없다.
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        // 빈 곳을 누르면 키보드를 내린다.
        onTap: _unfocus,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            22,
            10,
            22,
            22 + MediaQuery.paddingOf(context).bottom,
          ),
          child: _body(),
        ),
      ),
    ),
  );

  Widget _body() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Greeting(widget.member.maskedName),
      const SizedBox(height: 26),
      Semantics(
        header: true,
        child: KeepWordsText(
          '중복 선택 가능',
          style: AppText.itemName.copyWith(fontSize: 16, letterSpacing: -0.4),
        ),
      ),
      const SizedBox(height: 9),
      for (final reason in _reasons)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ChoiceRow(
            reason,
            value: _picked.contains(reason),
            onChanged: (on) => setState(
              () => on ? _picked.add(reason) : _picked.remove(reason),
            ),
          ),
        ),
      const SizedBox(height: 6),
      KeepWordsText(
        '직접 입력 (${_text.text.characters.length} / $_max)',
        semanticsLabel: '직접 입력, $_max자 중 ${_text.text.characters.length}자',
        style: AppText.item,
      ),
      const SizedBox(height: 10),
      InputBox(
        label: '탈퇴 이유 직접 입력',
        hint: '소중한 의견을 들려주세요.',
        controller: _text,
        lines: 2,
        minHeight: 80,
        keyboardType: TextInputType.multiline,
        inputFormatters: [
          LengthLimitingTextInputFormatter(
            _max,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
          ),
        ],
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      // 명세의 유의사항(MBR-39)과 내용이 다르다. 개발할 때 바꾼다.
      KeepWordsText(
        '회원 탈퇴 시 개인정보 및 포인트/쿠폰/스탬프 등의 정보가 모두 삭제됩니다. '
        '추후 재가입하여도 해당 정보는 복구되지 않습니다.',
        style: AppText.item.copyWith(color: AppColors.hint),
      ),
      const SizedBox(height: 6),
      Align(
        alignment: Alignment.centerLeft,
        child: CheckOption(
          '탈퇴 유의사항을 확인했습니다.',
          round: true,
          value: _agreed,
          onChanged: (on) => setState(() {
            _agreed = on;
            _missing = false;
          }),
        ),
      ),
      // 오류 문구가 나타나도 아래 버튼이 움직이지 않는다.
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 25),
        child: ExcludeSemantics(
          excluding: !_missing,
          child: InputNote(
            '탈퇴 유의사항 확인을 선택하지 않았습니다.',
            error: true,
            visible: _missing,
          ),
        ),
      ),
      AppButton.look('회원탈퇴 및 데이터 삭제하기', ButtonLook.active, onTap: _leave),
    ],
  );
}

/// 맨 위 회색 카드.
class _Greeting extends StatelessWidget {
  const _Greeting(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Container(
    // 시안의 여백(위 32 · 아래 38)에서 글자 줄의 위아래 여백을 뺀 값이다.
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
    decoration: BoxDecoration(
      color: AppColors.page,
      borderRadius: BorderRadius.circular(38),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        KeepWordsText.rich(
          TextSpan(
            children: [
              TextSpan(text: '$name님,\n'),
              const TextSpan(
                text: '탈퇴 이유를 알려주세요.',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
          style: AppText.headline,
        ),
        const KeepWordsText('더 좋은 서비스를 제공하기 위해 노력하겠습니다.', style: AppText.item),
      ],
    ),
  );
}
