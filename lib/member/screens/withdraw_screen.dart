import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../navigation/screen_frame.dart';
import '../../navigation/screens.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form_parts.dart';
import '../../home/home_location.dart';
import '../../home/location.dart';
import '../../home/location_consent.dart';
import '../../search/search_screen.dart';
import '../member_api.dart';
import '../member_rules.dart';
import '../member_scope.dart';

/// 회원탈퇴(F-WTHDRW).
class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  static const _commentMax = 200;

  final _selected = <WithdrawReason>{};
  final _comment = TextEditingController();
  bool _noticeRead = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _comment.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_noticeRead) {
      await appNav.alert('탈퇴 유의사항 확인을 선택하지 않았습니다.');
      return;
    }
    final session = MemberScope.read(context);
    setState(() => _busy = true);
    try {
      await session.api.withdraw(
        reasons: _selected,
        comment: _comment.text.trim(),
      );
      try {
        await locationConsent.purge();
      } catch (e, st) {
        // 탈퇴는 끝났으므로 안내와 화면 이동은 그대로 한다.
        reportLocationError(e, st, 'purge');
      }
      homeLocation.set((place: null, failed: false));
      try {
        await RecentSearches.clear();
      } catch (e, st) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: e,
            stack: st,
            library: 'RecentSearches',
          ),
        );
      }
      await appNav.alert('회원탈퇴가 완료되었습니다.');
      appNav.goTab(AppScreen.home);
      session.value = null;
    } on MemberError catch (e) {
      // 접속이 끝난 것은 MemberSession 이 알린다.
      if (mounted && e != MemberError.signedOut) await appNav.alert(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = MemberScope.of(context).value;
    return ScreenFrame(
      screen: AppScreen.withdraw,
      busy: _busy,
      background: Colors.white,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.page,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${maskName(member?.name ?? '')}님의 탈퇴 이유',
                  style: AppText.title,
                ),
                const SizedBox(height: 6),
                const Text('더 좋은 서비스를 제공하기 위해 노력하겠습니다.', style: AppText.note),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const FieldLabel('중복선택 가능'),
          for (final reason in WithdrawReason.values)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                border: Border.all(
                  color: _selected.contains(reason)
                      ? AppColors.primary
                      : AppColors.fieldLine,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: CheckRow(
                value: _selected.contains(reason),
                label: Text(reason.title, style: AppText.body),
                onChanged: (v) => setState(
                  () => v ? _selected.add(reason) : _selected.remove(reason),
                ),
              ),
            ),
          const SizedBox(height: 14),
          FieldLabel(
            '직접입력 (${_comment.text.characters.length} / $_commentMax)',
          ),
          TextField(
            controller: _comment,
            minLines: 3,
            maxLines: 6,
            maxLength: _commentMax,
            style: AppText.body,
            decoration: InputDecoration(
              counterText: '',
              hintText: '탈퇴 이유(선택)',
              hintStyle: AppText.body.copyWith(color: AppColors.muted),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.fieldLine),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const FieldLabel('탈퇴 유의사항'),
          const _Notice(
            '바로 삭제되는 정보: 이메일, 비밀번호, 이름, 휴대폰번호, 즐겨찾기, 수신 동의, 위치기반서비스 동의 기록',
          ),
          const _Notice('보관되는 정보: 주문·결제 기록 5년(전자상거래법), 로그인 기록 3개월'),
          const _Notice('같은 이메일로 바로 다시 가입할 수 있으며, 예전 주문내역은 이어지지 않습니다.'),
          const SizedBox(height: 8),
          CheckRow(
            value: _noticeRead,
            label: const Text('탈퇴 유의사항을 확인했습니다.', style: AppText.body),
            onChanged: (v) => setState(() => _noticeRead = v),
          ),
          const SizedBox(height: 16),
          AppButton('회원탈퇴 및 데이터 삭제하기', onTap: _busy ? null : _submit),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('· ', style: AppText.note),
        Expanded(child: Text(text, style: AppText.note)),
      ],
    ),
  );
}
