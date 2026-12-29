import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/input_box.dart';
import '../../widgets/input_text.dart';
import '../../widgets/small_button.dart';
import '../../widgets/top_nav.dart';
import '../../widgets/white_card.dart';
import '../on_entered.dart';
import '../password_sheets.dart';
import '../sample_member.dart';
import '../store_parts.dart';
import 'leave_screen.dart';

/// 내정보 수정을 열면서 함께 띄울 시트. 가이드 목록에서 쓴다.
enum InfoSheet { check, reset }

/// 내정보 수정(Figma 46:2783). 모양과 문구는 시안, 동작은 명세(F-MYINFO · PL-MEMBER)를 따른다.
class EditInfoSampleScreen extends StatefulWidget {
  const EditInfoSampleScreen({
    super.key,
    this.member = const SampleMember(),
    this.canEditName = true,
    this.sheet,
    this.onSaved,
  });

  final SampleMember member;

  /// 시안은 이름을 고칠 수 있고 명세는 읽기만 한다(MBR-32). false 면 이름이 읽기 전용이 되고
  /// 저장할 것이 없어 [저장하기]를 숨긴다.
  final bool canEditName;
  final InfoSheet? sheet;

  /// 이름을 저장한 회원.
  final ValueChanged<SampleMember>? onSaved;

  @override
  State<EditInfoSampleScreen> createState() => _EditInfoSampleScreenState();
}

class _EditInfoSampleScreenState extends State<EditInfoSampleScreen>
    with OnEntered {
  late var _saved = widget.member.name;
  late final _name = TextEditingController(text: _saved);
  late final _email = TextEditingController(text: widget.member.email);
  late final _phone = TextEditingController(text: widget.member.phone);

  String get _typed => _name.text.trim();
  bool get _changed => _typed != _saved;

  @override
  VoidCallback? get onEntered => switch (widget.sheet) {
    InfoSheet.check => _resetPassword,
    InfoSheet.reset => resetPassword,
    null => null,
  };

  @override
  void dispose() {
    for (final c in [_name, _email, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  static void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  /// 현재 비밀번호가 맞아야 새 비밀번호를 정한다(MBR-31).
  Future<void> _resetPassword() async {
    // 시트를 닫은 뒤 이름 칸의 키보드가 다시 올라오지 않게 한다.
    _unfocus();
    if (await checkPassword() && mounted) await resetPassword();
  }

  /// 저장한 이름으로 회원탈퇴를 연다.
  void _leave() {
    _unfocus();
    appNav.push<void>(
      AppScreen.search,
      args: LeaveSampleScreen(member: SampleMember(name: _saved)),
    );
  }

  void _save() {
    _unfocus();
    setState(() => _saved = _typed);
    _name.text = _saved;
    widget.onSaved?.call(
      SampleMember(
        name: _saved,
        email: widget.member.email,
        phone: widget.member.phone,
      ),
    );
    appNav.toast('저장되었습니다.');
  }

  @override
  Widget build(BuildContext context) => BackScope(
    screen: AppScreen.search,
    dirty: _changed,
    askLeave: askLeave,
    child: SampleFrame(
      header: TopNav(
        title: '내정보 수정',
        onBack: appNav.back,
        // 제목 자리가 없어지지 않게 글자가 커지는 정도를 제한한다.
        action: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: SmallButton(
            '회원탈퇴',
            onTap: _leave,
            color: AppColors.primary,
            border: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(8, 5, 8, 4),
          ),
        ),
      ),
      line: false,
      body: ColoredBox(
        color: AppColors.page,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          // 빈 곳을 누르면 키보드를 내린다.
          onTap: _unfocus,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              AppSpace.edge,
              22,
              AppSpace.edge,
              22 + MediaQuery.paddingOf(context).bottom,
            ),
            child: _body(),
          ),
        ),
      ),
    ),
  );

  Widget _body() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      WhiteCard(
        children: [
          InputBox(
            label: '이메일',
            showLabel: true,
            fixed: true,
            controller: _email,
          ),
          const SizedBox(height: 16),
          const InputTitle('비밀번호'),
          const SizedBox(height: 8),
          AppButton.look('비밀번호 재설정', ButtonLook.gray, onTap: _resetPassword),
          const SizedBox(height: 16),
          InputBox(
            label: '이름',
            showLabel: true,
            required: widget.canEditName,
            fixed: !widget.canEditName,
            controller: _name,
            keyboardType: TextInputType.name,
            inputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.name],
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          InputBox(
            label: '휴대폰 번호',
            showLabel: true,
            fixed: true,
            controller: _phone,
          ),
          const SizedBox(height: 8),
          // 본인인증을 붙이기 전의 실제 앱에는 없는 버튼이다(MBR-33).
          AppButton.look('변경하기', ButtonLook.gray, onTap: noop),
          const SizedBox(height: 12),
          const InputNote('번호를 바꾸려면 본인인증을 다시 해야 해요.'),
        ],
      ),
      if (widget.canEditName) ...[
        const SizedBox(height: 20),
        AppButton.look(
          '저장하기',
          ButtonLook.active,
          onTap: _changed && _typed.isNotEmpty ? _save : null,
        ),
      ],
      const SizedBox(height: 20),
      const AppFooter(
        links: [
          ('회사정보', noop),
          ('이용약관', noop),
          ('이용안내', noop),
          ('개인정보처리방침', noop),
        ],
      ),
    ],
  );
}
