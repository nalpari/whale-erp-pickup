import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/input_box.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/motion.dart';
import '../../widgets/pickup_logo.dart';
import '../../widgets/select_options.dart';
import '../../widgets/top_nav.dart';
import 'find_account_screen.dart';

/// 로그인 시안(Figma 3:298). 참고용이라 로그인과 입력 확인은 하지 않는다.
/// 찾기 링크 두 개만 아이디 · 비밀번호 찾기 시안의 해당 탭으로 이어진다.
class LoginSampleScreen extends StatefulWidget {
  const LoginSampleScreen({super.key});

  @override
  State<LoginSampleScreen> createState() => _LoginSampleScreenState();
}

class _LoginSampleScreenState extends State<LoginSampleScreen> {
  final _email = TextEditingController(text: 'haeun.lee@gmail.com');
  final _password = TextEditingController();
  bool _keep = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  static void _none() {}

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Material(
      color: AppColors.page,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        // 빈 곳을 누르면 키보드를 내린다.
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Column(
          children: [
            const ColoredBox(
              color: Colors.white,
              child: SafeArea(bottom: false, child: TopNav(title: '로그인')),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    22,
                    64,
                    22,
                    22 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: _form(),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _form() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Center(child: PickupLogo.dark()),
      const SizedBox(height: 32),
      AutofillGroup(
        child: Column(
          children: [
            InputBox(
              label: '이메일',
              hint: '이메일을 입력해 주세요',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              inputAction: TextInputAction.next,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
            ),
            const SizedBox(height: 8),
            InputBox(
              label: '비밀번호',
              hint: '비밀번호를 입력해 주세요',
              controller: _password,
              password: true,
              inputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      AppButton.look('LOGIN', ButtonLook.dark, onTap: _none),
      // 시안의 간격은 18 · 24. 누르는 칸(44)이 보이는 줄(28)보다 위아래로 8 크다.
      const SizedBox(height: 10),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        // 좁은 폰이나 큰 글자에서는 두 줄이 된다.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ToggleOption(
              '자동 로그인',
              value: _keep,
              onChanged: (v) => setState(() => _keep = v),
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _link('아이디 찿기', FindTab.id),
                Container(
                  width: 1,
                  height: 11,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  color: AppColors.soft,
                ),
                _link('비밀번호 찿기', FindTab.password),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      AppButton.look('WHALE ORDER 회원가입', ButtonLook.active, onTap: _none),
    ],
  );

  Widget _link(String text, FindTab tab) => Tappable(
    onTap: () => appNav.push<void>(
      AppScreen.search,
      args: BackScope(
        screen: AppScreen.search,
        child: FindAccountSampleScreen(tab: tab),
      ),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: KeepWordsText(
          text,
          style: AppText.itemSub.copyWith(color: AppColors.ink),
        ),
      ),
    ),
  );
}
